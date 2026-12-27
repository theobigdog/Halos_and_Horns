# A clock's hands and whatever swings in it (clock_props.gd), going by this computer's own clock: nothing is sent, and on any one screen
# every clock, a real one or a demon in one, shows the same moment and swings together. (Two players far apart each see their own time.)
# Children Hour, Minute, Second (as many as there are) turn here; a node with the meta "swing", [axis, how far, seconds there and back], sways.
extends Node3D

static var hold := -1.0      # (seconds since midnight, for pictures and tests: stands still at that)

var whirl := 0.0             # (E: 0 to 1, once round for the short hand and three times for the long one; clock_props.gd pose)
var _parts := []
var _swings := []


# Seconds since midnight, by the clock on the wall of whoever is looking.
static func now() -> float:
	if hold >= 0.0:
		return hold
	return fposmod(Time.get_unix_time_from_system() + 60.0 * float(_zone()), 86400.0)


static var _bias := 0
static var _asked := -1000000
static func _zone() -> int:   # (asked once a minute: summer time comes in the night)
	var t := Time.get_ticks_msec()
	if t - _asked > 60000:
		_asked = t
		_bias = int(Time.get_time_zone_from_system()["bias"])
	return _bias


func _ready() -> void:
	for n: String in ["Hour", "Minute", "Second"]:
		_parts.append(get_node_or_null(n))
	for c in get_children():
		if c.has_meta("swing"):
			_swings.append(c)
	show_time(now())


# (The clock is read once a picture, for all of them: read by each, two were a few ms apart now and then on a busy PC.)
static var _frame := -1
static var _then := 0.0
static func _this_picture() -> float:
	if _frame != Engine.get_process_frames():
		_frame = Engine.get_process_frames()
		_then = now()
	return hold if hold >= 0.0 else _then


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		show_time(_this_picture())


func show_time(t: float) -> void:
	if _parts.is_empty():
		return
	if _parts[0] != null:
		(_parts[0] as Node3D).rotation.z = -TAU * (fposmod(t / 43200.0, 1.0) + whirl)
	if _parts[1] != null:
		(_parts[1] as Node3D).rotation.z = -TAU * (fposmod(t / 3600.0, 1.0) + 3.0 * whirl)
	if _parts[2] != null:   # (a step a second, with the little kick back it stops with)
		var s := floorf(t)
		var f := t - s
		var step := 1.0 - (1.0 - smoothstep(0.0, 0.07, f)) + 0.12 * sin(clampf((f - 0.07) / 0.12, 0.0, 1.0) * PI)
		(_parts[2] as Node3D).rotation.z = -TAU * fposmod((s - 1.0 + step) / 60.0, 1.0)
	for c: Node3D in _swings:
		var w: Array = c.get_meta("swing")
		c.basis = Basis(w[0], float(w[1]) * sin(TAU * fposmod(t / float(w[2]), 1.0)))
