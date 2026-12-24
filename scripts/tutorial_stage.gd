# One of the Tutorial's little stages (Dec 23, a sample: not in any menu yet). A clip is not a recorded video: it is a
# small live scene in a world of its own (a SubViewport's), played with the game's own bodies, props and effects, on a
# clock that loops. So it costs no download, is as sharp as the screen, and shows a skill as the game shows it today.
# A clip (tutorial_leap.gd) extends this: it puts its actors out in `_set_up`, and `_play` says what happens when.
#
# The stage stands far from the middle of the map (FAR): the game looks some things up by place, whatever world they are
# in (Rides.carried_velocity, the basketball hoops), and a clip open during a round must not ride somebody's carousel.
# Nothing here touches the round, the network or the global random numbers.
extends Node3D

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Effects = preload("res://scripts/effects.gd")
const DemonBlast = preload("res://scripts/demon_blast.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Knock = preload("res://scripts/knock.gd")
const Skills = preload("res://scripts/skills.gd")

const FAR := Vector3(2000.0, 0.0, 2000.0)
# A jump, as player.gd works it out: gravity x tuning "gravity_scale", and "fall_multiplier" more on the way down.
const GRAVITY := 9.8 * 1.35
const FALL_MULT := 1.5

# A still evening sky with a few soft clouds (nothing in it moves, so it is worked out once for the lighting).
const SKY := """
shader_type sky;
uniform vec3 low;
uniform vec3 high;
uniform vec3 cloud;
uint uh(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h2(vec2 p) { return float(uh(uint(int(p.x) + 40000) * 7919u + uint(int(p.y) + 40000)) & 65535u) / 65535.0; }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec2 q = vec2(atan(EYEDIR.x, -EYEDIR.z) * 5.0, up * 16.0);
	float n = vn(q) * 0.5 + vn(q * 2.1 + 3.7) * 0.3 + vn(q * 4.3 + 9.1) * 0.2;
	vec3 c = mix(low, high, pow(up, 0.55));
	COLOR = mix(c, cloud, smoothstep(0.5, 0.72, n) * 0.75 * smoothstep(0.0, 0.12, up));
}
"""

signal cue(what: String, at: float)      # something the card shows or plays ("press:leap", "sound:boom"...)
signal looped

var team := "angel"
var length := 8.0
var t := 0.0                             # seconds into the clip, by its own clock
var rate := 1.0                          # how fast that clock runs (a moment of slow motion)
var cam: Camera3D
var angel: Node3D
var demon: Node3D
var ready_to_play := false               # both bodies are there (they are built in the background)
var _cues: Array = []                    # [time, Callable], in order
var _next := 0
var _furnished := false                  # the set and the actors are in place
var _own: Array = []                     # what this round of the loop put out (freed at the next)
var _stage: Node3D                       # everything stands under this, at FAR


func _ready() -> void:
	_stage = Node3D.new()
	_stage.position = FAR
	add_child(_stage)
	_light()
	cam = Camera3D.new()
	cam.near = 0.1
	cam.far = 120.0
	_stage.add_child(cam)
	cam.current = true
	# (a piece a frame: the hedge alone takes a third of a second the first time)
	for piece in _scenery():
		await get_tree().process_frame
		if not is_inside_tree():
			return   # (closed again already)
		_stage.add_child(piece.call())
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_set_up()
	_furnished = true


func _set_up() -> void:
	pass


# The clip's story: [seconds, what to do], in order.
func _play() -> Array:
	return []


# Every frame, by the clip's own clock (moving the actors and the camera).
func _tick(_delta: float) -> void:
	pass


func _light() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	var holy := team == "angel"
	sm.shader = Shader.new()
	sm.shader.code = SKY
	sm.set_shader_parameter("low", Color(1.0, 0.87, 0.66) if holy else Color(0.85, 0.27, 0.08))
	sm.set_shader_parameter("high", Color(0.3, 0.53, 0.9) if holy else Color(0.1, 0.03, 0.07))
	sm.set_shader_parameter("cloud", Color(1.0, 0.97, 0.9) if holy else Color(0.2, 0.06, 0.06))
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.84, 0.86) if holy else Color(0.8, 0.6, 0.6)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = not (Graphics.potato and Graphics.quality == 0)   # (the game's own bloom, so effects glow as they do in a round)
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 0.95
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_color = Color(1.0, 0.94, 0.84) if holy else Color(1.0, 0.72, 0.52)
	sun.light_energy = 1.25
	sun.shadow_enabled = not (Graphics.potato and Graphics.quality == 0)   # (as the game does)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26.0
	add_child(sun)


# A garden of the clip's own team: lawn and hedge for the angels, cinders and briar for the demons.
func _scenery() -> Array:
	var holy := team == "angel"
	var out := []
	for b in [["grass" if holy else "hell_cinders", Vector3(44, 0.1, 26), Vector3(0, -0.13, -4)],
			["paving" if holy else "hell_brimstone", Vector3(13, 0.1, 6.4), Vector3(0, -0.1, 0.2)],
			["hedge_tall_blossom" if holy else "hedge_tall_thorn", Vector3(28, 2.4, 1.4), Vector3(0, -0.05, -7.0)]]:
		out.append(func() -> Node3D:
			var g: Node3D = GroundBlock.make(b[0], b[1])
			g.position = b[2]
			return g)
	out.append(_floor)
	return out


# One flat floor to stand and tumble on, exactly at y = 0 where the paving's top is.
func _floor() -> Node3D:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	return floor_body


# ---------------------------------------------------------------- the clock

func restart() -> void:
	for n in _own:
		if is_instance_valid(n):
			n.queue_free()
	_own.clear()
	t = 0.0
	rate = 1.0
	_next = 0
	_cues = _play()


static func _built(b: Node) -> bool:
	return is_instance_valid(b) and (not ("pending" in b) or str(b.get("pending")) == "")


func _process(delta: float) -> void:
	if not ready_to_play:
		if _furnished and (angel == null or _built(angel)) and (demon == null or _built(demon)):
			ready_to_play = true
			restart()
		else:
			return
	t += delta * rate
	while _next < _cues.size() and t >= _cues[_next][0]:
		var what: Callable = _cues[_next][1]
		_next += 1
		what.call()
	_tick(delta * rate)
	if t >= length:
		looped.emit()
		restart()


func say(what: String) -> void:
	cue.emit(what, t)


# ---------------------------------------------------------------- the actors

func put(node: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	_stage.add_child(node)
	node.position = at
	node.rotation.y = yaw
	return node


# A loose prop, as the map has them (the same look, shape and tumbling); gone at the end of this round of the loop.
class Loose extends StaticBody3D:
	var prop_type := ""


func prop(type_name: String, at: Vector3, yaw := 0.0) -> Loose:
	var p := Loose.new()
	p.prop_type = type_name
	p.set_meta("prop_type", type_name)
	var look := PropLib.make_visual(type_name)
	look.set_meta("built", look.transform)
	p.add_child(look)
	var shape := CollisionShape3D.new()
	shape.shape = PropLib.make_shape(type_name)
	shape.position.y = PropLib.height(type_name) / 2.0
	p.add_child(shape)
	put(p, at, yaw)
	_own.append(p)
	return p


# Send every loose prop near `center` (the stage's own metres) flying, as main._blast_props does.
func blast(center: Vector3, radius: float, strength: float) -> void:
	for p in _own:
		if not is_instance_valid(p) or not p is Loose:
			continue
		var flat: Vector3 = p.position - center
		flat.y = 0.0
		var d := flat.length()
		if d > radius:
			continue
		var power := strength * (1.0 - d / radius * 0.7)
		var k := Knock.on(null, p, -1, true)
		k.hit((flat / d if d > 0.05 else Vector3.RIGHT) * power + Vector3.UP * power * 0.4)


# Where a place on the stage is on the clip's picture (pixels).
func on_screen(at: Vector3) -> Vector2:
	return cam.unproject_position(_stage.to_global(at))
