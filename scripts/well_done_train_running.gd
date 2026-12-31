# The little train of the Hot Line as it goes round (well_done_train.gd lays the track, builds the cars and calls this Train), and the line it
# runs on. In a script of its own, so that a finished one (finished_pieces.gd) is put back without the building one and all that brings.
extends Node3D

const INSET := 0.135                       # the track's middle from the edge
const BEND := 0.6                          # its curves
const HEAD := 0.058                        # the top of the rails
const SPEED := 0.85                        # m/s (a first guess: a lap of the kitchen takes 1 min 48 s)
const GROWN := 1.2                         # the cars are drawn at 1 and shown this big
const LOUD := -6.0                         # dB, its rattle, a quiet file (first guesses, these three: the shelf is 3.75 m up, nobody's ear gets nearer than 2.5)
const NEAR := 3.0                          # m: as loud as that so near...
const HEARD := 10.0                        # ...and no further than this
const WHISTLES := 100.0                    # s from one whistle to the next (a first guess): not quite a lap, so it is never twice at the same corner
const WHISTLE_LOUD := -9.0                 # dB
const WHISTLE_HEARD := 24.0                # m (a first guess): much further than the rattle, or hardly anybody would ever hear it
const THROW := 0.011                       # how far the engine's rods go round
const RD := "res://scripts/rides.gd"
var line: Line
var cars := []            # [node, how far its middle is behind the engine's, half its wheelbase]
var rods: Node3D
var voice: AudioStreamPlayer3D
var whistle: AudioStreamPlayer3D
var _blown := false       # (this time's whistle has begun)
static var _rides: GDScript


func _ready() -> void:
	var sfx: GDScript = load("res://scripts/sfx.gd")
	voice = AudioStreamPlayer3D.new()
	voice.name = "Rattle"
	sfx.put(voice, sfx.file("train_rattle"))
	voice.volume_db = LOUD
	voice.unit_size = NEAR
	voice.max_distance = HEARD
	add_child(voice)
	whistle = AudioStreamPlayer3D.new()
	whistle.name = "Whistle"
	sfx.put(whistle, sfx.file("train_whistle"))
	whistle.volume_db = WHISTLE_LOUD
	whistle.unit_size = NEAR
	whistle.max_distance = WHISTLE_HEARD
	add_child(whistle)
	if _rides == null:
		_rides = load(RD)
	voice.position = (cars[cars.size() / 2][0] as Node3D).position
	voice.play(fposmod(_rides.host_now(), voice.stream.get_length()))


func _process(_delta: float) -> void:
	voice.stream_paused = not is_visible_in_tree()
	if is_visible_in_tree():
		if _rides == null:
			_rides = load(RD)
		go(_rides.host_now())
		blow(_rides.host_now())
	elif _blown:
		whistle.stop()
		_blown = false


# How far into its whistle it is at the time t (seconds), or -1: every game works out the same.
static func whistling(t: float, long: float) -> float:
	var x := fposmod(t, WHISTLES)
	return x if x < long else -1.0


# (who comes in the middle of it hears the rest of it; a frame or two late, and it still begins at its beginning)
func blow(t: float) -> void:
	var x := whistling(t, whistle.stream.get_length())
	if x >= 0.0 and not _blown:
		whistle.play(x if x > 0.15 else 0.0)
	_blown = x >= 0.0


# Where it is at the time t: the whole of it follows from that.
func go(t: float) -> void:
	var s := fposmod(t * SPEED, line.long)
	for c: Array in cars:
		var mid := s - float(c[1])
		var a: Vector3 = line.at(mid + float(c[2]))[0]
		var b: Vector3 = line.at(mid - float(c[2]))[0]
		var way := (a - b).normalized()
		(c[0] as Node3D).transform = Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)).scaled(Vector3.ONE * GROWN), (a + b) * 0.5 + Vector3(0, HEAD, 0))
	if voice != null:
		voice.position = (cars[cars.size() / 2][0] as Node3D).position
	if whistle != null:
		whistle.position = (cars[0][0] as Node3D).position
	if rods != null:
		var turn := fposmod(s / (0.029 * GROWN), TAU)
		rods.position = Vector3(cos(turn), -sin(turn), 0.0) * THROW


# ---------------------------------------------------------------- the line it runs on

# The loop for a room `w` by `d`: a rectangle with round corners, counted along its middle, seen from above against the clock.
class Line extends RefCounted:
	var half := Vector2.ONE       # from the middle to the straight's line
	var r := BEND
	var long := 1.0
	var _runs := []               # [length, where it starts, its way, turn (+-1 / r or 0)]

	func _init(w := 4.0, d := 3.0, inset := INSET, bend := BEND) -> void:
		r = bend
		half = Vector2(maxf(w * 0.5 - inset, bend + 0.05), maxf(d * 0.5 - inset, bend + 0.05))
		var at := Vector2(-(half.x - r), half.y)     # the front straight, going +x
		var way := Vector2(1, 0)
		long = 0.0
		for i in 4:
			var run := 2.0 * ((half.x if i % 2 == 0 else half.y) - r)
			_runs.append([run, at, way, 0.0])
			at += way * run
			_runs.append([PI * 0.5 * r, at, way, 1.0])
			var left := Vector2(way.y, -way.x)       # (z is down the page: left of +x is -z)
			at += (way + left) * r
			way = left
			long += run + PI * 0.5 * r

	# [where, its way] s meters along, `out` meters to the right of it.
	func at(s: float, out := 0.0) -> Array:
		s = fposmod(s, long)
		for e: Array in _runs:
			if s <= float(e[0]) or e == _runs[-1]:
				var way: Vector2 = e[2]
				var p: Vector2 = e[1]
				var left := Vector2(way.y, -way.x)
				if float(e[3]) > 0.0:
					var a := minf(s, float(e[0])) / r
					p += (way * sin(a) + left * (1.0 - cos(a))) * r
					way = way * cos(a) + left * sin(a)
					left = Vector2(way.y, -way.x)
				else:
					p += way * s
				p -= left * out
				return [Vector3(p.x, 0.0, p.y), Vector3(way.x, 0.0, way.y)]
			s -= float(e[0])
		return [Vector3.ZERO, Vector3.RIGHT]

	# Where it has to be cut to be drawn: the ends of the straights, and `n` steps round each corner.
	func cuts(n: int) -> Array:
		var out := []
		var s := 0.0
		for e: Array in _runs:
			var parts := n if float(e[3]) > 0.0 else maxi(ceili(float(e[0]) / 20.0), 1)
			for i in range(1, parts):
				out.append(s + float(e[0]) * i / parts)
			s += float(e[0])
			out.append(s)
		out.push_front(0.0)
		return out
