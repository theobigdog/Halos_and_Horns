# What works in the opera house (choir_pieces.gd), and what an instrument says when it is knocked.
#
# THE CURTAIN ("choir_curtain") runs shut or open when its power link is switched (power_links.gd), in about three seconds. Pulled again
# on its way it turns round from where it is. Only the link's count is ever sent, and whether that is odd is all there is to know: a round
# starts with it open, and whoever joins later finds it as it is, there at once and without a sound. Its two halves (choir_things.gd half)
# have no collision: it can't push, trap or carry anybody. It hides people, so it is the same on every graphics setting and from any distance.
#
# THE ORGAN'S KEYS ("choir_keys") play one chord each time their link is switched, on or off: five in turn by the link's count, so that
# everybody hears the same one. Never as a round starts or for somebody joining.
#
# A KNOCKED INSTRUMENT (SAYS, on every map): which sound, and how it is heard. When, is the host's to say, and it says it alike for a real
# one, a practice bot and a player who looks like one: main.gd _jingle.
#
# As museum_alarm.gd: a node with this script on the piece, made by add().
extends Node3D

const Sfx = preload("res://scripts/sfx.gd")
const CP = preload("res://scripts/classic_props.gd")
const PropLib = preload("res://scripts/prop_library.gd")

const WIDE := 9.5            # m: a half of the curtain, drawn shut...
const OPEN := 0.14           # ...and what is left of that when it is open, bunched up at its outer edge
const RUN := 3.0             # s from one end to the other (assets/sfx/curtain_run.ogg: the halves arrive at 2.7, the cloth hangs still at 3.5)
const LEAST := 0.4           # ...and this share of it at least, however short the way (first guess)

# [which sound, how near it is as loud as recorded (m), dB, dB at most, heard up to (m)]. All first guesses. A taunt (-10 LUFS, unit 6) next to
# them: the organ (-13 LUFS) is about even through the whole building, and softer than one near by.
const HEARD := {"curtain": [10.0, -2.0, 0.0, 70.0], "organ": [24.0, -12.0, -9.0, 200.0], "knock": [5.0, -3.0, 0.0, 45.0]}

# An instrument's number, as it is sent, is its place in here: new ones go at the END. (The synthesizer has no sound of its own.)
const SAYS := [["band_accordion", "accordion"], ["band_bagpipes", "bagpipes"], ["band_bass", "bass"], ["band_bassdrum", "bassdrum"],
		["band_guitar", "guitar"], ["band_harpsichord", "harpsichord"], ["band_lute", "lute"], ["band_organ", "organ"], ["band_snare", "snare"],
		["band_tambourine", "tambourine"], ["band_trumpet", "trumpet"], ["band_tuba", "tuba"], ["band_violin", "violin"], ["band_xylophone", "xylophone"],
		["choir_harp", "harp"], ["choir_case", "case"], ["choir_music_stand", "stand"]]
const TAKES := 3

@export var kind := ""
var shut := false            # the curtain: where it is, or is going
var sounds := []             # the last few it has made (for the tests)
var _at := 0.0               # 0 open, 1 shut
var _from := 0.0
var _speed := 0.0            # a second
var _from_speed := 0.0
var _gone := 0.0
var _long := RUN
var _voice: AudioStreamPlayer3D

static var _halves := {}     # sg -> [[bucket, mesh], ...]
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


static func add(root: Node3D, what: String) -> void:
	var works: Node3D = load("res://scripts/choir_works.gd").new()
	works.name = "Works"
	works.kind = what
	root.add_child(works)
	if what != "choir_curtain":
		return
	var pieces: GDScript = load("res://scripts/choir_pieces.gd")
	for sg: float in [1.0, -1.0]:
		var half := Node3D.new()
		half.name = "Right" if sg > 0.0 else "Left"
		half.position.x = WIDE * sg   # (it shrinks toward its outer edge)
		half.scale.x = OPEN
		for e: Array in _half(sg):
			var mi := MeshInstance3D.new()
			mi.name = str(e[0]).to_pascal_case()
			mi.mesh = e[1]
			mi.position.x = -WIDE * sg
			mi.set_meta("no_collide", true)
			mi.set_meta("keep_far", true)   # (perf.gd: never faded out, nor cheaper on Low)
			pieces.dress(mi, e[0])
			half.add_child(mi)
		works.add_child(half)


static func _half(sg: float) -> Array:
	_guard.lock()
	if not _halves.has(sg):
		var k := {}
		var things: GDScript = load("res://scripts/choir_things.gd")
		things.call("half", k, sg)
		var out := []
		var names := k.keys()
		names.sort()
		for b: String in names:
			var mesh := CP._end(k[b], true)
			if mesh.get_surface_count() > 0:
				out.append([b, mesh])
		_halves[sg] = out
	var made: Array = _halves[sg]
	_guard.unlock()
	return made


func _ready() -> void:
	set_process(false)


# Its link was switched and has been switched `count` times by now. -1: nobody has just done it (a round starts, somebody joins).
func switched(on: bool, count: int) -> void:
	if kind == "choir_curtain":
		if count < 0:
			_put(on)
		elif on != shut:
			_run(on)
	elif kind == "choir_keys" and count >= 0:
		_say(chord(count), "organ", Vector3(0.0, 1.5, 0.0))


# ---------------------------------------------------------------- the curtain

func _put(on: bool) -> void:
	shut = on
	_at = 1.0 if on else 0.0
	_speed = 0.0
	set_process(false)
	_hush()
	_show()


func _run(on: bool) -> void:
	shut = on
	_from = _at
	_from_speed = _speed
	_gone = 0.0
	_long = RUN * maxf(absf((1.0 if on else 0.0) - _at), LEAST)
	set_process(true)
	_say(Sfx.file("curtain_run"), "curtain", Vector3(0.0, 2.5, 0.0), RUN - _long)   # (from the middle of the stage; its thump comes as the curtain stops)


func _process(delta: float) -> void:
	_gone += delta
	var to := 1.0 if shut else 0.0
	if _gone >= _long:
		_at = to
		_speed = 0.0
		set_process(false)
	else:   # (a curve that leaves with the speed it had and comes to a stop: heavy cloth doesn't turn on the spot)
		var u := _gone / _long
		var was := _at
		_at = clampf(lerpf(_from, to, u * u * (3.0 - 2.0 * u)) + _from_speed * _long * u * (1.0 - u) * (1.0 - u), 0.0, 1.0)
		_speed = (_at - was) / maxf(delta, 0.0001)
	_show()


func _show() -> void:
	for side: String in ["Left", "Right"]:
		var half := get_node_or_null(side) as Node3D
		if half != null:
			half.scale.x = lerpf(OPEN, 1.0, _at)


# ---------------------------------------------------------------- the organ

# The first press plays the first, the fifth the one that brings it home.
static func chord(count: int) -> AudioStream:
	match posmod(count, 5):
		1: return Sfx.file("organ_chord_a")
		2: return Sfx.file("organ_chord_b")
		3: return Sfx.file("organ_chord_c")
		4: return Sfx.file("organ_chord_d")
	return Sfx.file("organ_chord_e")


# ---------------------------------------------------------------- sounds

# (one at a time: what still sounds dies away under the new one)
func _say(stream: AudioStream, how: String, at: Vector3, from := 0.0) -> void:
	sounds = (sounds + [stream.resource_path.get_file().get_basename()]).slice(-8)
	_hush()
	if DisplayServer.get_name() != "headless":
		_voice = _play(self, stream, how, at, from)


func _hush() -> void:
	if is_instance_valid(_voice):
		var tw := _voice.create_tween()
		tw.tween_property(_voice, "volume_db", -60.0, 0.4)
		tw.tween_callback(_voice.queue_free)
	_voice = null


static func _play(parent: Node, stream: AudioStream, how: String, at: Vector3, from := 0.0) -> AudioStreamPlayer3D:
	var h: Array = HEARD[how]
	var v := AudioStreamPlayer3D.new()
	Sfx.put(v, stream)
	v.unit_size = h[0]
	v.volume_db = h[1]
	v.max_db = h[2]
	v.max_distance = h[3]
	parent.add_child(v)
	v.position = at
	v.finished.connect(v.queue_free)
	v.play(from)
	return v


# ---------------------------------------------------------------- a knocked instrument

# The number of what somebody or something looks like (-1: it makes no sound).
static func number(type_name: String) -> int:
	var t := PropLib.base_type(type_name)
	for i in SAYS.size():
		if SAYS[i][0] == t:
			return i
	return -1


static func knock(n: int, take: int) -> AudioStream:
	return Sfx.file("knock_%s_%s" % [SAYS[n][1], "abc"[take]])


# Every screen, as the host says (main.gd fx "jingle"). `parent` stands at the world's middle.
static func jingle(parent: Node, n: int, at: Vector3, take: int) -> void:
	if n >= 0 and n < SAYS.size() and take >= 0 and take < TAKES and at.is_finite():
		_play(parent, knock(n, take), "knock", at)
