# A blessing's card in the wardrobe (Ted, Dec 2: they were "just showing up as colored spheres. Can we provide
# actual previews of some sort, for what the projectile will look like?"): the real throw, the same look the game
# draws, sailing across a little stage of its own again and again, trail, sparkles and all. It flies on a set
# path (projectile.gd's `showcase`): it hits nothing, hurts nothing, makes no sound. Its picture is drawn only
# while its card is on screen, and nothing is thrown while the card is hidden.
#   BlessingPreview.new("feather")  -> a SubViewport; put it under the card, show get_texture()
extends SubViewport

const Projectile = preload("res://scripts/projectile.gd")
const Blessings = preload("res://scripts/blessings.gd")
const FLIGHT := 0.85            # seconds to cross the card
const PAUSE := 0.3              # then a breath before the next one
const FROM := Vector3(-0.9, -0.52, -0.25)
const TO := Vector3(0.9, -0.36, 0.25)
const ARC := 0.5                # how high it rises on the way (m)

var kind := "holy_light"
var _stage: Node3D
var _shot: Node3D
var _t := 0.0


func _init(k := "holy_light") -> void:
	kind = k


func _ready() -> void:
	size = Vector2i(176, 200)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.78, 0.85)
	env.glow_enabled = true   # (the game's own bloom, so it glows as it does in a round)
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)
	add_child(sun)
	_stage = Node3D.new()
	add_child(_stage)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.position = Vector3(0, 0.1, 1.8)
	add_child(cam)
	cam.look_at(Vector3(0, -0.05, 0))
	_t = FLIGHT + PAUSE   # (the first throw straight away)


func _process(delta: float) -> void:
	var card := get_parent() as CanvasItem
	if card != null and not card.is_visible_in_tree():
		_drop()   # (another tab, or the wardrobe shut: nothing flying unseen)
		_t = FLIGHT + PAUSE
		return
	_t += delta
	if _t >= FLIGHT + PAUSE:
		_t = 0.0
		_throw()
	if _shot == null:
		return
	if _t >= FLIGHT:
		_shot.call("_leave_trail")   # (its trail fades out behind it, as a real one does)
		_drop()
		return
	var f := _t / FLIGHT
	_shot.position = FROM.lerp(TO, f) + Vector3.UP * ARC * sin(PI * f)
	_shot.set("velocity", (TO - FROM) / FLIGHT + Vector3.UP * ARC * PI * cos(PI * f) / FLIGHT)


func _throw() -> void:
	_drop()
	var p := Projectile.new()
	p.color = Blessings.color(kind) if kind in Blessings.names() else (Color("#c9a3ff") if kind == "sara_pixie" else Color(1, 0.9, 0.4))
	p.kind = kind
	p.visual_only = true
	p.showcase = true
	p.damage = 0
	p.position = FROM
	p.velocity = (TO - FROM) / FLIGHT + Vector3.UP * ARC * PI / FLIGHT
	_stage.add_child(p)
	_shot = p


func _drop() -> void:
	if is_instance_valid(_shot):
		_shot.queue_free()
	_shot = null
