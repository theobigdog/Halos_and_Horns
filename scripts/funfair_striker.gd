# The bell and hammer game's works (funfair_pieces.gd "nr_striker"): its link sends the puck up the tower (power_links.gd). How high it
# gets comes from how often the link has been worked, which every game knows, so all see the same throw and nothing new is sent. It never looks at
# who struck, or whether anybody did. First guesses, all of them.
extends Node3D

const HEIGHTS := [0.30, 0.62, 0.14, 0.80, 1.0, 0.47, 0.88, 0.22, 0.71, 0.94, 1.0, 0.38, 0.55]   # 1: it rings
const RISE := 4.0          # m from its rest to the bell

var throws := 0            # (for the tests)
var _peak := 0.0
var _since := 0.0
var _rung := false


static func height(count: int) -> float:
	return HEIGHTS[posmod(count - 1, HEIGHTS.size())]


func _ready() -> void:
	set_process(false)


func strike(count: int) -> void:
	throws += 1
	_peak = height(count)
	_since = 0.0
	_rung = false
	set_process(true)


func _process(delta: float) -> void:
	_since += delta
	var half := 0.30 + 0.42 * _peak
	var t := _since / half
	var puck := get_node_or_null(^"Puck") as Node3D
	if puck != null:
		puck.position.y = maxf(RISE * _peak * (1.0 - (t - 1.0) * (t - 1.0)), 0.0)
	if t >= 1.0 and not _rung:
		_rung = true
		if _peak >= 1.0 and DisplayServer.get_name() != "headless":
			_ring()
	if t >= 2.0:
		if puck != null:
			puck.position.y = 0.0
		set_process(false)


func _ring() -> void:
	var sfx: GDScript = load("res://scripts/sfx.gd")
	var v := AudioStreamPlayer3D.new()
	sfx.put(v, sfx.file("prop_ding"))
	v.unit_size = 8.0
	v.max_distance = 60.0
	v.position.y = RISE + 0.2
	add_child(v)
	v.finished.connect(v.queue_free)
	v.play()
