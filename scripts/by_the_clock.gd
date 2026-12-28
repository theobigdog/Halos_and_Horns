# The released game goes by the clock: a second of play takes a second, for everybody alike, whatever the engine was told on
# its command line. It never waits in an ordinary game, which is always a little behind the clock and never ahead of it.
# (Tests run from source, where --fixed-fps may play as fast as the PC can: switches.gd released().)
extends RefCounted

const SPARE := 0.25   # s: how far ahead the game may be before it waits. (After a standstill the engine catches up by 8 steps, 0.13 s.)
const LONGEST := 0.1  # s: one wait. The line and the window are looked after in between

static var _keeper: RefCounted

var _ahead := 0.0     # s: how much further the game is than the clock (never less than 0: a slow game isn't owed anything)
var _was := -1        # usec
var _steps := 0


static func start(tree: SceneTree) -> void:
	Engine.time_scale = 1.0
	if _keeper == null:
		_keeper = new()
		tree.process_frame.connect(_keeper._picture)


func _picture() -> void:
	var steps := Engine.get_physics_frames()
	var on := float(steps - _steps) / Engine.physics_ticks_per_second
	_steps = steps
	var rest := wait(on, Time.get_ticks_usec())
	if rest > 0:
		OS.delay_usec(rest)


# The game went on by `seconds` since the last time, and by the clock it is `at` (usec) now. -> how long to wait (usec).
func wait(seconds: float, at: int) -> int:
	_ahead = maxf(_ahead + seconds - (at - _was) / 1000000.0, 0.0) if _was >= 0 else 0.0
	_was = at
	return int(clampf(_ahead - SPARE, 0.0, LONGEST) * 1000000.0)
