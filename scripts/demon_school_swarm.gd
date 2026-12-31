# The burning aeroplanes mob an angel upstairs (Ted, Dec 14: "when an angel runs into the upstairs demon school, can
# the air planes start to circle them or something like this? All just fun particle effects if possible").
# One of these hangs in each demon school (demon_school.gd dress()). It watches only this screen's own player: while
# they are an angel upstairs in this school, it tells the aeroplanes' shaders (demon_school_chase.gd set_chase())
# to break off their flights one after another, circle over the angel's head for a while, then go back. Looks only:
# nothing is sent, nothing collides, nothing changes the game; a demon's screen never sees it (so it gives nobody
# away). A soft papery whoosh as they swoop in. All the numbers are first guesses.
extends Node3D

const P = preload("res://scripts/demon_school_plan.gd")
const Chase = preload("res://scripts/demon_school_chase.gd")
const Sfx = preload("res://scripts/sfx.gd")

const CIRCLE := 14.0       # seconds from the swoop until they break off (less if the angel leaves)
const REST := 25.0         # after they are all back, how long before they mob anyone again
const LOOK := 0.15         # how often an idle school looks for an angel upstairs (seconds)
const FOLLOW := 4.0        # how quickly the ring's middle catches up with the angel (1/s)
const WHOOSH_DB := -13.0

static var _driver: Node = null    # the one school driving the shared materials just now
static var _whoosh_wav: AudioStreamWAV

var _t := -1.0             # seconds into the chase (-1: none)
var _upto := CIRCLE        # when they break off
var _rest := 0.0
var _look := 0.0
var _at := Vector3.ZERO
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	name = "PlaneChase"


func _exit_tree() -> void:
	if _driver == self:
		_driver = null
		Chase.set_chase(-1000.0, Vector3.ZERO, CIRCLE)


# This screen's own player, when they are an angel upstairs in this school; null otherwise.
func _angel() -> Node3D:
	var mg := get_tree().get_first_node_in_group("main_game")
	if mg == null:
		return null
	var mode = mg.get("mode")
	if mode != "practice" and mode != "online":
		return null
	var pl = mg.get("player")
	if pl == null or not is_instance_valid(pl) or not pl.is_inside_tree() or pl.get("role") != "angel":
		return null
	var lp: Vector3 = global_transform.affine_inverse() * (pl as Node3D).global_position
	if absf(lp.x) > P.IX - 0.1 or absf(lp.z) > P.IZ - 0.1 or lp.y < P.F2 - 0.3 or lp.y > P.CEIL - 0.5:
		return null
	return pl


func _process(dt: float) -> void:
	if _t < 0.0:
		_rest -= dt
		_look -= dt
		if _rest > 0.0 or _look > 0.0:
			return
		_look = LOOK
		if _driver != null and is_instance_valid(_driver) and _driver != self:
			return
		var pl := _angel()
		if pl == null:
			return
		_driver = self
		_t = 0.0
		_upto = CIRCLE
		_at = pl.global_position
		_whoosh(pl.global_position)
	else:
		_t += dt
		if _t < _upto:
			var pl := _angel()
			if pl != null:
				_at = _at.lerp(pl.global_position, 1.0 - exp(-FOLLOW * dt))
			else:
				_upto = _t   # the angel has gone (or is no angel now): back to their flights from here
		if _t > Chase.chase_done(_upto):
			_t = -1.0
			_rest = REST
			_driver = null
			Chase.set_chase(-1000.0, Vector3.ZERO, CIRCLE)
			return
	Chase.set_chase(_t, _at, _upto)


# A papery rush: noise swelled up and down through a sweeping band, with a little crackle of the burning paper.
func _whoosh(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _whoosh_wav == null:
		_whoosh_wav = _make_whoosh()
	if _sound == null:
		_sound = AudioStreamPlayer3D.new()
		_sound.bus = Sfx.BUS
		_sound.volume_db = WHOOSH_DB
		_sound.unit_size = 4.0
		_sound.max_distance = 25.0
		add_child(_sound)
	_sound.stream = _whoosh_wav
	_sound.global_position = at + Vector3.UP * 1.6
	_sound.play()


static func _make_whoosh() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6061
	var seconds := 1.8
	var n := int(Sfx.RATE * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var lp2 := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) / Sfx.RATE
		var u := t / seconds
		var env := pow(sin(PI * pow(u, 0.7)), 2.0)
		# a band of noise sweeping up then down (two one-pole filters, their difference)
		var cut := lerpf(0.04, 0.22, sin(PI * u))
		var x := rng.randf_range(-1.0, 1.0)
		lp += (x - lp) * cut
		lp2 += (x - lp2) * cut * 0.25
		bp = lp - lp2
		# flutter: paper riding the air, about 11 times a second
		var flutter := 0.75 + 0.25 * sin(TAU * 11.0 * t + sin(TAU * 1.3 * t) * 2.0)
		var s := bp * env * flutter * 1.6
		if rng.randf() < 0.0025 * env:   # a crackle now and then
			s += rng.randf_range(-0.35, 0.35) * env
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 24000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = Sfx.RATE
	wav.data = data
	return wav
