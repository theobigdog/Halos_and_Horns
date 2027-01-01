# The voice out of Take a Number's loudspeakers (office_pieces.gd "tn_speaker"). It has two reasons to speak and no others: the host's clock
# (Rides.host_now, so every screen hears the same words at the same time), and somebody pressing the intercom's button, which asks everybody to
# remain seated (its power link: power_links.gd). A voice that noticed players would point at the demons.
extends Node3D

static var Rides: GDScript:   # (not a preload: that reads the whole of it once more, though it is there)
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides
const EVERY := 100.0        # as office_numbers.gd ROUND: the round of the board
# [when in that round, what it says]: the board's own words come when it drops to 6; the other place goes to one of REST in turn
const DROP := [64.8, "office_now_serving_six"]
const REST_AT := 22.0
const REST := ["office_wait_important", "office_remain_seated", "office_form_one", "office_no_exit"]
const PRESSED := "office_remain_seated"

var said := 0               # how often it has begun (for the tests)
var saying := ""
var _last := -1.0
var _voice: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("office_speaker")


# Pressed by its link: the count only ever goes up in a round.
func set_count(n: int, loud := true) -> void:
	if n > 0 and loud:
		say(PRESSED)


# What is due between two moments of the host's clock ("": nothing). Never two in one go.
static func due(a: float, b: float) -> String:
	if b <= a or b - a > 2.0:   # (the clock jumped, or the game hung: nothing is made up for)
		return ""
	var turn := floori(b / EVERY)
	for e: Array in [[REST_AT, REST[posmod(turn, REST.size())]], DROP]:
		var at := turn * EVERY + float(e[0])
		if a < at and b >= at:
			return e[1]
	return ""


func _process(_delta: float) -> void:
	var t: float = Rides.host_now()
	var words := due(_last, t) if _last >= 0.0 else ""
	_last = t
	if words != "":
		say(words)


func say(words: String) -> void:
	if _voice != null and _voice.playing:   # (it never talks over itself: leaning on the button gets you nothing)
		return
	said += 1
	saying = words
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var sfx: GDScript = load("res://scripts/sfx.gd")
	if not sfx.FILES.has(words):
		return
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.unit_size = 4.5         # (they all speak at the same moment: the nearest is what one hears, the next one 4 to 9 dB under it or more)
		_voice.max_distance = 22.0
		_voice.volume_db = -7.0
		add_child(_voice)
	sfx.put(_voice, sfx.file(words))
	_voice.bus = sfx.VOICE_BUS         # (every word of it counts, and its room is recorded with it)
	_voice.play()
