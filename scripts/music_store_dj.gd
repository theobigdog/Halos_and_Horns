# The squirrel on the music store's DJ table (music_store.gd makes him and calls this DJSquirrel). In a script of his own, so that a finished
# store (finished_pieces.gd) is put back without that one being read: half a second, for him alone.
#
# His little idle animations (Dec 17): every few seconds (GAP, at random) one of ANIMS: grooving to the beat, a fist pump, an air
# scratch, a tail flick, a look round, a couple of hops. Looks only, on each screen's own clock and its own RandomNumberGenerator (never
# the global one): nothing is sent, nothing decided, and screens needn't agree.
# Cheap: idle, a timer; in an animation, a handful of floats and four pivots' transforms a frame; nothing allocated.
# Only while on screen (the "Seen" notifier); off screen he finishes nothing and stands at rest.
# Every number here is a first guess.
extends Node3D

const ANIMS := ["groove", "pump", "scratch", "flick", "look", "hop"]
const LENGTH := {"groove": 4.0, "pump": 2.4, "scratch": 2.6, "flick": 1.4, "look": 2.8, "hop": 1.0}
const GAP := [3.0, 8.0]   # seconds between two animations
const BEAT := 0.5         # 120 bpm
var _rng := RandomNumberGenerator.new()
var _anim := -1
var _last := -1
var _t := 0.0
var _wait := 0.0
var _body: Node3D
var _head: Node3D
var _arm: Node3D
var _tail: Node3D
var _body_at := Vector3.ZERO


func _ready() -> void:
	_body = get_node("Body")
	_head = get_node("Body/Head")
	_arm = get_node("Body/Arm")
	_tail = get_node("Body/Tail")
	_body_at = _body.position
	_rng.seed = 26171 + get_instance_id()
	_wait = _rng.randf_range(1.5, GAP[1])
	set_process(false)
	var seen := get_node_or_null("Seen") as VisibleOnScreenNotifier3D
	if seen != null:
		seen.screen_entered.connect(set_process.bind(true))
		seen.screen_exited.connect(_off_screen)


func _off_screen() -> void:
	set_process(false)
	if _anim >= 0:
		_anim = -1
		_wait = _rng.randf_range(GAP[0], GAP[1])
		pose("rest", 0.0)


func _process(delta: float) -> void:
	if _anim < 0:
		_wait -= delta
		if _wait > 0.0:
			return
		var n := _rng.randi_range(0, ANIMS.size() - 2)
		_anim = n if n < _last or _last < 0 else n + 1   # (never the same one twice running)
		_last = _anim
		_t = 0.0
	_t += minf(delta, 0.1)
	var name: String = ANIMS[_anim]
	if _t >= float(LENGTH[name]):
		_anim = -1
		_wait = _rng.randf_range(GAP[0], GAP[1])
		pose("rest", 0.0)
		return
	pose(name, _t)


# The figurine `t` seconds into animation `name` ("rest": as drawn). Also for preview tools.
func pose(name: String, t: float) -> void:
	var e := 1.0   # (eases each animation in and out)
	if LENGTH.has(name):
		e = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(float(LENGTH[name]) - 0.35, float(LENGTH[name]), t))
	var b_rot := Vector3.ZERO
	var b_up := 0.0
	var b_squash := 0.0
	var h_rot := Vector3.ZERO
	var a_rot := Vector3.ZERO
	var t_rot := Vector3.ZERO
	var beat := fposmod(t / BEAT, 1.0)
	match name:
		"groove":   # nodding on every beat, bobbing at the knees, the tail swaying over two
			var dip := 0.5 - 0.5 * cos(TAU * beat)
			h_rot.x = 0.2 * dip * e
			b_up = -0.004 * dip * e
			b_squash = 0.03 * dip * e
			b_rot.z = 0.05 * sin(PI * t / BEAT) * e
			t_rot.z = 0.14 * sin(PI * t / BEAT) * e
		"pump":   # four fist pumps, nodding with them
			var p := pow(sin(PI * fposmod(t / 0.6, 1.0)), 2.0)
			a_rot.x = 0.95 * p * e
			h_rot.x = 0.12 * p * e
			b_up = 0.004 * p * e
			t_rot.x = -0.08 * p * e
		"scratch":   # the raised paw comes down in front of him and scratches an imaginary record, head bobbing
			var down := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(float(LENGTH[name]) - 0.5, float(LENGTH[name]) - 0.05, t))
			a_rot.x = 1.45 * down
			a_rot.y = 0.32 * sin(TAU * t * 3.2) * smoothstep(0.4, 0.6, t) * down
			h_rot.x = (0.1 + 0.1 * (0.5 - 0.5 * cos(TAU * t * 3.2))) * down
			b_rot.x = 0.07 * down
		"flick":   # the tail flicks side to side, quick and dying away, lifting a little
			t_rot.z = 0.4 * sin(TAU * t * 2.6) * exp(-2.2 * t) * smoothstep(0.0, 0.08, t)
			t_rot.x = -0.12 * sin(PI * t / float(LENGTH[name]))
		"look":   # a look over at the decks (his body turning with it), a glance at the room, then back
			var y := 0.45 * smoothstep(0.1, 0.55, t) - 0.7 * smoothstep(1.3, 1.7, t) + 0.25 * smoothstep(2.1, 2.6, t)
			b_rot.y = y * 0.55
			h_rot.y = y * 0.45
			h_rot.z = -0.12 * y
		"hop":   # two little hops, squashing as he lands
			var u := fposmod(t / 0.5, 1.0)
			b_up = 0.022 * sin(PI * u) * e
			b_squash = -0.06 * exp(-pow((u - 0.02) / 0.08, 2.0)) * e
			t_rot.x = 0.18 * sin(PI * u) * e
			a_rot.x = 0.25 * sin(PI * u) * e
	_body.position = _body_at + Vector3(0, b_up, 0)
	_body.rotation = b_rot
	_body.scale = Vector3(1.0 - b_squash * 0.5, 1.0 + b_squash * -1.0, 1.0 - b_squash * 0.5) if b_squash != 0.0 else Vector3.ONE
	_head.rotation = h_rot
	_arm.rotation = a_rot
	_tail.rotation = t_rot
