# What works the Great Press (halo_works_press.gd draws it): the node "Works" (halo_works_pieces.gd _works) carries this. In a script of its own, so
# that a finished press (finished_pieces.gd) is put back without the one that draws it.
#
# stroke() is called by the press's power link (power_links.gd) each time its lever is switched either way: the ram comes down, thumps, rests,
# and goes up again in a burst of steam. Nothing else sets it off, ever, and it takes no notice of anybody. Every game plays its own stroke
# when the switch arrives; all of it follows from the seconds since then, so they all see the same.
extends Node3D

const RAM_AT := Vector3(0, 2.62, 0)        # the ram's origin at rest: the middle of its punch's face
const STROKE := 1.155                      # m it comes down

# A stroke, in seconds.
const FALL := [0.15, 1.25]                 # the ram comes down, and strikes at the second: as in assets/sfx/great_press.ogg (tools/sound_lab/great_press.py)
const RISE := [1.85, 4.55]
const LONG := 5.2

var strokes := 0                           # how often it has begun (for the tests)
var stamping := false
var since := 0.0                           # seconds into the stroke
var _turning: ShaderMaterial               # this press's own copies: another one stands still meanwhile
var _steam: ShaderMaterial
var _cloud: MeshInstance3D
var _voice: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("great_press")
	set_process(false)


# Its link was switched, either way: one stroke. A stroke under way is never started over.
func stroke() -> void:
	if stamping:
		return
	stamping = true
	strokes += 1
	since = 0.0
	_own()
	set_process(true)
	if DisplayServer.get_name() == "headless":
		return
	if _voice == null:
		if not ResourceLoader.exists("res://assets/sfx/great_press.ogg"):
			return
		var sfx: GDScript = load("res://scripts/sfx.gd")
		_voice = AudioStreamPlayer3D.new()
		sfx.put(_voice, sfx.file("great_press"))
		_voice.unit_size = 9.0
		_voice.max_distance = 90.0
		_voice.volume_db = -9.0              # (as the museum's alarm bell: heard in the hall, softly next door, and no taunt is lost in it)
		add_child(_voice)
	_voice.play()


# The first time: copies of the two materials that change during a stroke.
func _own() -> void:
	if _turning != null or get_parent() == null:
		return
	var turning := get_parent().get_node_or_null(^"HpTurn") as MeshInstance3D
	if turning != null and turning.material_override is ShaderMaterial:
		_turning = turning.material_override.duplicate()
		turning.material_override = _turning
	_cloud = get_parent().get_node_or_null(^"HpSteam") as MeshInstance3D
	if _cloud != null and _cloud.material_override is ShaderMaterial:
		_steam = _cloud.material_override.duplicate()
		_cloud.material_override = _steam


func _process(delta: float) -> void:
	since += delta
	if since >= LONG:
		stamping = false
		since = 0.0
		set_process(false)
	_show(since)


# Everything as it is t seconds into a stroke (0: at rest).
func _show(t: float) -> void:
	var r: Node3D = null
	if get_parent() != null:
		r = get_parent().get_node_or_null(^"Ram") as Node3D
	if r != null:
		r.position = RAM_AT - Vector3(0.0, STROKE * down(t), 0.0)
	if _turning != null:
		_turning.set_shader_parameter("run", smoothstep(0.0, LONG, t))
		_turning.set_shader_parameter("press", pressure(t))
		_turning.set_shader_parameter("lamp", (0.55 + 0.45 * cos(t * TAU * 1.6)) * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(float(RISE[1]), RISE[1] + 0.4, t)))
		_turning.set_shader_parameter("hot", 0.0 if t < FALL[1] else exp(-(t - FALL[1]) * 0.75) * (1.0 - smoothstep(LONG - 1.2, LONG, t)))
	if _cloud != null:
		_cloud.visible = t > FALL[1] and t < FALL[1] + 3.2
		if _steam != null:
			_steam.set_shader_parameter("since", t - FALL[1])


# How far down the ram is, 0 to 1: gathering speed, then a shiver, a rest, and up without haste.
static func down(t: float) -> float:
	if t <= FALL[0] or t >= RISE[1]:
		return 0.0
	if t < FALL[1]:
		var u: float = (t - FALL[0]) / (FALL[1] - FALL[0])
		return 0.32 * u * u + 0.68 * pow(u, 5.0)
	var on: float = t - FALL[1]
	if t < RISE[0]:
		return 1.0 - 0.014 * exp(-on * 13.0) * absf(sin(on * 46.0))
	return 1.0 - smoothstep(float(RISE[0]), float(RISE[1]), t)


# What the gauges say, 0 to 1: it builds, jumps with the thump, and is let out.
static func pressure(t: float) -> float:
	if t < FALL[1]:
		return 0.72 * smoothstep(0.0, float(FALL[1]), t)
	var on: float = t - FALL[1]
	return (exp(-on * 0.95) * (1.0 + 0.06 * sin(on * 21.0) * exp(-on * 2.5)) - 0.28 * exp(-on * 30.0)) * (1.0 - smoothstep(LONG - 1.0, LONG, t))
