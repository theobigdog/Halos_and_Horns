# Wing and a Prayer (Ted, Dec 31: "The Angel jumps into the air, desperately flapping its fairly useless wings to hover for a couple seconds and get a
# good look around"): how it looks and sounds, on every screen. The body: HoverFlap.add(player) makes the clip "Hover_Flap", arms and wings beating for
# all they're worth, legs pedaling for more. character_rig.gd plays it while `hovering`, wing_motion.gd beats the wings. The sound: one of these on the body.
# How high and how long is skills.gd's (HOVER_...), what it does to us is player.gd's (hover_left).
extends Node3D

const DashPunch = preload("res://scripts/dash_punch.gd")
const FastFlight = preload("res://scripts/fast_flight.gd")
const Sfx = preload("res://scripts/sfx.gd")
const NAME := "Hover_Flap"
const LENGTH := 0.76       # s: twice up and down with the arms, once round with the legs
const WINGS := 2.1         # how much faster than a demon's flight the wings beat
const REACH := 30.0        # m: how far off it is heard. (Flapping like that is no secret)
const UP := {
	"lean": 4.0, "turn": [3.0, 0.0, -3.0], "head": -4.0,
	"arm.r": ["c", Vector3(-0.8, 0.5, 0.06), Vector3(-0.62, 0.78, 0.12)],
	"arm.l": ["c", Vector3(0.8, 0.5, 0.06), Vector3(0.62, 0.78, 0.12)],
	"leg.r": [Vector3(-0.1, -0.74, 0.66), Vector3(-0.04, -0.95, -0.3), Vector3(0.0, -0.75, 0.66)],
	"leg.l": [Vector3(0.1, -0.97, -0.2), Vector3(0.04, -0.72, -0.68), Vector3(0.0, -0.9, -0.3)],
}
const DOWN := {
	"lean": -3.0, "turn": [-3.0, 0.0, 3.0], "head": -8.0,
	"arm.r": ["c", Vector3(-0.84, -0.52, 0.1), Vector3(-0.66, -0.74, 0.2)],
	"arm.l": ["c", Vector3(0.84, -0.52, 0.1), Vector3(0.66, -0.74, 0.2)],
	"leg.r": [Vector3(-0.1, -0.97, -0.2), Vector3(-0.04, -0.72, -0.68), Vector3(0.0, -0.9, -0.3)],
	"leg.l": [Vector3(0.1, -0.74, 0.66), Vector3(0.04, -0.95, -0.3), Vector3(0.0, -0.75, 0.66)],
}
const BEATS := ["melee_pillow_1", "melee_pillow_2", "melee_pillow_3"]   # a pillow is a bag of feathers too

static var _made := {}

var _left := 0.0
var _next := 0.0
var _n := 0
var _voice: AudioStreamPlayer3D


static func add(ap: AnimationPlayer) -> void:
	if ap == null or not ap.has_animation(DashPunch.SOURCE):
		return
	var lib := ap.get_animation_library("")
	var found := ap.get_parent().find_children("*", "Skeleton3D", true, false) if ap.get_parent() else []
	if lib == null or found.is_empty():
		return
	var src := ap.get_animation(DashPunch.SOURCE)
	var key := src.get_instance_id()
	if not _made.has(key):
		var legs := []
		for l in DashPunch.LEGS.values():
			legs.append_array(l)
		_made[key] = FastFlight.between(src, found[0], UP, DOWN, LENGTH, func(bone: String, time: float) -> float:
			return 0.5 - 0.5 * cos(TAU * time / LENGTH * (1.0 if bone in legs else 2.0)))
	if lib.has_animation(NAME):
		if lib.get_animation(NAME) == _made[key]:
			return
		lib.remove_animation(NAME)
	lib.add_animation(NAME, _made[key])


# The flapping is heard from `body` for so many seconds (again: for longer). `off`: how far away what stands here is from the ear, against a round
# (the Tutorial's clips: skill_fx.gd).
static func sounds(body: Node3D, seconds: float, off := 1.0) -> Node3D:
	var it: Node3D = body.get_node_or_null("HoverFlap")
	if it == null:
		it = load("res://scripts/hover_flap.gd").new()
		it.name = "HoverFlap"
		it._voice = AudioStreamPlayer3D.new()
		it._voice.unit_size = 6.0 * off
		it._voice.max_distance = REACH * off
		it._voice.max_polyphony = 3
		it._voice.volume_db = -7.0
		it.add_child(it._voice)
		it._voice.position.y = 1.2
		body.add_child(it)
	it._left = seconds
	it._next = 0.0
	return it


func stop() -> void:
	_left = 0.0


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_next -= delta
	if _next > 0.0:
		return
	_next = LENGTH * 0.5   # (on every beat down)
	Sfx.put(_voice, Sfx.file(BEATS[_n % BEATS.size()]))
	_voice.pitch_scale = [1.25, 1.1, 1.38, 1.18][_n % 4]
	_voice.play()
	_n += 1
