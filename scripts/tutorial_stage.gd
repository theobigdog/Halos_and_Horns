# One of the Tutorial's little stages (Dec 23-24). A clip is not a recorded video: it is a small live scene in a world of
# its own (a SubViewport's), played with the game's own bodies, props, skills and effects, on a clock that loops. So it
# costs no download, is as sharp as the screen, and shows a skill as the game shows it today.
# A clip (tutorial_leap.gd is the one to copy) extends this: `_set_up` casts its actors, `_play` says what happens when.
#
#   actors   cast("angel", at, yaw) in _set_up; go() turn_to() hop() shove() act() move them; hide_as(demon, "barrel")
#   things   prop("crate", at); blessing() orb() book() fireball() cherub() vortex() pickup(): the game's own
#   effects  SkillFx.show(self, "stomp", [...]): what a round shows (places in it are the world's: w(at))
#   picture  shot(from, at, fov, secs): the camera; slow(rate); veil: a color over everything
#   marks    press() wait_key() tag() pop() ring() bar() aim(): drawn over the clip by tutorial_card.gd, at the screen's sharpness
#   Places are the stage's own metres: x to the right, y up, z toward the camera; the floor is y = 0. All a clip makes is
#   gone at the end of its loop, and the actors are back where they were cast.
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
const SkillFx = preload("res://scripts/skill_fx.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Projectile = preload("res://scripts/projectile.gd")
const Blessings = preload("res://scripts/blessings.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const Cherub = preload("res://scripts/cherub.gd")
const Vortex = preload("res://scripts/vortex.gd")
const Fire = preload("res://scripts/fire.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const OffMain = preload("res://scripts/off_main.gd")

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

const BUSES := Sfx.CLIP_BUSES            # every sound of a clip goes through these (to the game's two effects channels), so the voice can be heard

static var _sky_shader: Shader
static var _drawn := {}                  # the gardens and other scenery this run has drawn before (see _ready)
static var try_floor := []               # (tools/tutorial_view.gd: other ground kinds, to look at)

signal pressed(key: String, mark: Dictionary)   # a key went down in the clip (the card's own key goes down with it)
signal looped

var team := "angel"
var looks := {}                          # {"angel": outfit, "demon": outfit}: what they wear (starter looks if not said)
var length := 8.0
var stands_off := 3.0                    # a clip is watched from about 10 m, a player from 3 to 4: what is only heard close by carries that much further (skill_fx.gd)
var loud := 0.0                          # dB on all of this clip's sounds, so that no card is much louder than the next (_set_up says it)
var t := 0.0                             # seconds into the clip, by its own clock
var rate := 1.0                          # how fast that clock runs (a moment of slow motion)
var cam: Camera3D
var marks: Array = []                    # what is drawn over the clip (see "marks" below)
var veil := Color(0, 0, 0, 0)            # ...and a color over the whole of it
var ready_to_play := false               # the bodies are there (they are built in the background)
var _actors: Array = []                  # [body, where, yaw, role] as cast
var _cues: Array = []                    # [time, Callable], in order
var _next := 0
var _furnished := false                  # the set and the actors are in place
var _own: Array = []                     # what this round of the loop put out (freed at the next)
var _stage: Node3D                       # everything stands under this, at FAR
var _fx: Node3D                          # what the effects hang under, at the world's own middle (as in a round)
var _tweens: Array = []
var _goes := {}                          # body -> [where to, how fast]
var _turns := {}                         # body -> the yaw it is turning to
var _falls := {}                         # body -> its speed upward (in the air)
var _items: Node                         # the game's power-ups (powerups.gd), only for showing them
var _shake := 0.0
var _shot := []                          # [from, at, fov] now, ...
var _shot_from := []                     # ...what it is moving from,
var _shot_k := 1.0
var _shot_secs := 0.0


func _ready() -> void:
	_stage = Node3D.new()
	_stage.position = FAR
	add_child(_stage)
	_fx = Node3D.new()
	add_child(_fx)
	_items = PowerUps.new()
	_items.main = self
	add_child(_items)
	setup_buses()
	get_tree().node_added.connect(_on_node)
	_light()
	cam = Camera3D.new()
	cam.near = 0.1
	cam.far = 120.0
	_stage.add_child(cam)
	cam.current = true
	shot(Vector3(0, 2.5, 9.9), Vector3(0, 1.15, 0))
	# (A piece a frame: the hedge alone takes a third of a second the first time. And what the graphics card hasn't drawn
	# before is shown bit by bit, behind the card's turning wheel, first_draw.gd: in one go, a team's garden stopped the game
	# twice for 1.6 s. fx_warmup.gd mostly has both gardens drawn before anybody opens the Tutorial.)
	var garden := _scenery()
	var extra := _more_scenery()
	var new_ones: Array = []
	for i in garden.size() + extra.size():
		await get_tree().process_frame
		await OffMain.idle()   # (the piece of the menu's map a worker is still at is made with the same scripts)
		if not is_inside_tree():
			return   # (closed again already)
		var piece: Node3D = (garden[i] if i < garden.size() else extra[i - garden.size()]).call()
		_stage.add_child(piece)
		if not _drawn.has(team if i < garden.size() else (get_script() as Script).resource_path):
			FirstDraw.hide(piece)
			new_ones.append(piece)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if not new_ones.is_empty() and DisplayServer.get_name() != "headless":
		var view := get_viewport() as SubViewport
		var mode := view.render_target_update_mode if view != null else SubViewport.UPDATE_ALWAYS
		await FirstDraw.reveal(new_ones, view, false, 800)
		if not is_inside_tree():
			return
		if view != null:
			view.render_target_update_mode = mode
	_drawn[team] = true
	_drawn[(get_script() as Script).resource_path] = true
	_set_up()
	_sounds_at(loud)
	_furnished = true


func _set_up() -> void:
	pass


# All of this clip's sounds at `db` from now on: `loud`, unless one of them is far softer than the rest (tutorial_leap.gd).
func _sounds_at(db: float) -> void:
	for bus: String in BUSES:
		AudioServer.get_bus_effect(AudioServer.get_bus_index(bus), 0).volume_db = db


# What this clip has standing about besides the garden: Callables that each make one Node3D (a wall, a balcony), placed.
func _more_scenery() -> Array:
	return []


# The clip's story: [seconds, what to do], in order.
func _play() -> Array:
	return []


# Every frame, by the clip's own clock (what the helpers below don't do).
func _tick(_delta: float) -> void:
	pass


# Drawn over the clip by the card, last: `over` is the card's Overlay (its _p(place) gives a spot on the picture).
func draw_over(_over: Control) -> void:
	pass


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node):
		get_tree().node_added.disconnect(_on_node)


func _light() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	var holy := team == "angel"
	if _sky_shader == null:
		_sky_shader = load("res://scripts/shader_ahead.gd").of(SKY)
	sm.shader = _sky_shader
	sm.set_shader_parameter("low", Color(1.0, 0.87, 0.66) if holy else Color(0.62, 0.3, 0.24))
	sm.set_shader_parameter("high", Color(0.3, 0.53, 0.9) if holy else Color(0.13, 0.06, 0.13))
	sm.set_shader_parameter("cloud", Color(1.0, 0.97, 0.9) if holy else Color(0.24, 0.1, 0.13))
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.84, 0.86) if holy else Color(0.8, 0.68, 0.72)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0   # (as in a round, graphics.gd: without it fire, blessings and the vortex are one white blot)
	e.tonemap_exposure = 1.5
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.1
	e.adjustment_contrast = 1.04
	e.glow_enabled = not (Graphics.potato and Graphics.quality == 0)   # (the game's own bloom, so effects glow as they do in a round)
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 0.95
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# (a haze over the demons' loud red hedge, so that whoever stands before it is seen first; white wings want the green one as it is)
	e.fog_enabled = not holy
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.4, 0.24, 0.26)
	e.fog_sky_affect = 0.0
	e.fog_density = 0.72
	e.fog_depth_begin = 11.0
	e.fog_depth_end = 19.0
	Graphics.close_holes(e)   # (a Radeon left holes in what stands here)
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_color = Color(1.0, 0.94, 0.84) if holy else Color(1.0, 0.8, 0.66)
	sun.light_energy = 1.25
	sun.shadow_enabled = not (Graphics.potato and Graphics.quality == 0)   # (as the game does)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26.0
	add_child(sun)


# A garden of the clip's own team: lawn and hedge for the angels, cinders and briar for the demons.
func _scenery() -> Array:
	var holy := team == "angel"
	var out := []
	var kinds: Array = try_floor if not try_floor.is_empty() else (["grass", "paving", "hedge_tall_blossom"] if holy else ["hell_cinders", "granite", "hedge_tall_thorn"])
	for b in [[kinds[0], Vector3(44, 0.1, 26), Vector3(0, -0.13, -4)],
			[kinds[1], Vector3(13, 0.1, 6.4), Vector3(0, -0.1, 0.2)],
			[kinds[2], Vector3(28, 2.4, 1.4), Vector3(0, -0.05, -7.0)]]:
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
	for tw in _tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens.clear()
	for n in _own:
		if is_instance_valid(n):
			n.queue_free()
	_own.clear()
	for n in _fx.get_children():
		n.queue_free()
	_items.items.clear()
	_goes.clear()
	_turns.clear()
	_falls.clear()
	marks.clear()
	veil = Color(0, 0, 0, 0)
	for a in _actors:
		var body: Node3D = a[0]
		body.position = a[1]
		body.rotation = Vector3(0, a[2], 0)
		body.visible = true
		if "flying" in body:
			body.flying = false
			body.crouching = false
		if "_action_until" in body:
			body._action_until = 0.0   # (a pose from the end of the last round: the bodies time theirs by the wall's clock)
	t = 0.0
	rate = 1.0
	_shake = 0.0
	_next = 0
	_cues = _play()
	_cues.sort_custom(func(x, y): return x[0] < y[0])


static func _built(b: Node) -> bool:
	return is_instance_valid(b) and (not ("pending" in b) or str(b.get("pending")) == "")


func _process(delta: float) -> void:
	if not ready_to_play:
		if _furnished and _actors.all(func(a): return _built(a[0])):
			ready_to_play = true
			restart()
		else:
			return
	var d := delta * rate
	t += d
	while _next < _cues.size() and t >= _cues[_next][0]:
		var what: Callable = _cues[_next][1]
		_next += 1
		what.call()
	_move(d)
	_tick(d)
	_aim_camera(d)
	marks = marks.filter(func(m): return t < m["to"] and (m["who"] == null or is_instance_valid(m["who"])))
	if t >= length:
		looped.emit()
		restart()


# A tween of the clip's: over with it when the loop starts again.
func tween() -> Tween:
	var tw := create_tween()
	_tweens.append(tw)
	return tw


# ---------------------------------------------------------------- the actors

func put(node: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	_stage.add_child(node)
	node.position = at
	node.rotation.y = yaw
	return node


# A player in the clip's outfit for that team. Only in _set_up: it is there for every loop (put it out of sight, `visible`,
# for the ones it isn't in yet).
func cast(role: String, at: Vector3, yaw := 0.0) -> Node3D:
	var body := Bodies.make(role, look_of(role))
	put(body, at, yaw)
	_actors.append([body, at, yaw, role])
	return body


func look_of(role: String) -> Dictionary:
	var l: Dictionary = looks.get(role, {})
	return l if not l.is_empty() else Characters.default_outfit(role)


func role_of(body: Node3D) -> String:
	for a in _actors:
		if a[0] == body:
			return a[3]
	return ""


# The yaw that faces a place from another (a body faces -Z).
static func toward(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)


# Walk or run there in a straight line (m/s; a demon runs PropLib.speed(""), an angel 6, sprinting 9.6), facing that way.
func go(body: Node3D, to: Vector3, speed := 6.0, face := true) -> void:
	_goes[body] = [to, speed]
	if face:
		_turns[body] = toward(body.position, to)


func stop(body: Node3D) -> void:
	_goes.erase(body)


func going(body: Node3D) -> bool:
	return _goes.has(body)


func turn_to(body: Node3D, at: Vector3) -> void:
	_turns[body] = toward(body.position, at)


# Up off the ground this fast (an ordinary jump 5.6), and down again by the game's gravity.
func hop(body: Node3D, up := 5.6) -> void:
	_falls[body] = up


# Knocked there, as the game does it (main.gd _affect_demon).
func shove(node: Node3D, to: Vector3, secs := 0.3) -> void:
	stop(node)
	tween().tween_property(node, "position", to, secs)


# A one-off move of a body: "Throw", "Cheer", "Hit_A", "Spellcast_Shoot", or the first it knows of a list.
func act(body: Node3D, what, seconds := 0.7) -> void:
	if body.has_method("play_first"):
		body.play_first(what if what is Array else [what], seconds)


# The squash a hit demon gives (bot_demon.take_hit).
func flinch(node: Node3D) -> void:
	var look: Node3D = node.get_child(0) if node is Loose else node
	var full: Vector3 = look.scale
	var tw := tween()
	tw.tween_property(look, "scale", full * Vector3(1.15, 0.85, 1.15), 0.06)
	tw.tween_property(look, "scale", full, 0.1)


func _move(delta: float) -> void:
	for body in _goes.keys():
		var to: Vector3 = _goes[body][0]
		var flat := Vector3(to.x, body.position.y, to.z)
		body.position = body.position.move_toward(flat, _goes[body][1] * delta)
		if body.position.is_equal_approx(flat):
			_goes.erase(body)
	for body in _turns.keys():
		body.rotation.y = lerp_angle(body.rotation.y, _turns[body], 1.0 - exp(-14.0 * delta))
		if absf(angle_difference(body.rotation.y, _turns[body])) < 0.01:
			_turns.erase(body)
	for body in _falls.keys():
		_falls[body] -= GRAVITY * (FALL_MULT if _falls[body] < 0.0 else 1.0) * delta
		body.position.y += _falls[body] * delta
		if body.position.y <= 0.0 and _falls[body] < 0.0:
			body.position.y = 0.0
			_falls.erase(body)


# ---------------------------------------------------------------- the things

# A loose prop, as the map has them (the same look, shape and tumbling); gone at the end of this round of the loop.
class Loose extends StaticBody3D:
	var prop_type := ""


func prop(type_name: String, at: Vector3, yaw := 0.0) -> Loose:
	var p := Loose.new()
	p.prop_type = type_name
	p.set_meta("prop_type", type_name)
	OffMain.wait()   # (as above)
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


# The demon turns into a prop where it stands (the game's own puff), and the prop is what is left: move that one.
func hide_as(demon: Node3D, type_name: String, yaw := 0.0) -> Loose:
	poof(demon.position, Bodies.height_for("demon"))
	demon.visible = false
	return prop(type_name, demon.position, yaw)


# ...and back into itself, where the prop is now.
func unhide(demon: Node3D, disguise: Loose) -> void:
	if is_instance_valid(disguise):
		demon.position = Vector3(disguise.position.x, 0.0, disguise.position.z)
		_own.erase(disguise)
		disguise.queue_free()
	poof(demon.position, Bodies.height_for("demon"))
	demon.visible = true


func poof(at: Vector3, height := 1.1) -> void:
	Effects.transform_poof(_fx, w(at), height)


# A thrown blessing, of the kind this outfit throws, as hard as the button was held (player.gd). `from`, `to`: places.
func blessing(from: Vector3, to: Vector3, strength := 1.0) -> Projectile:
	var kind := str(look_of("angel").get("blessing", "holy_light"))
	var p := Projectile.new()
	p.kind = kind if Blessings.KINDS.has(kind) else "holy_light"
	p.color = Blessings.KINDS[p.kind]["color"]
	p.gravity = lerpf(16.0, 4.0, strength)
	return _throw(p, from, (to - from).normalized() * 80.0 * lerpf(0.35, 1.0, strength) + Vector3.UP * 0.6)


# The Vacuum Orb and the Holy Scripture in flight (main.gd _spawn_orb, _spawn_scripture); on_land(place on the stage).
func orb(from: Vector3, dir: Vector3, on_land: Callable) -> Projectile:
	var p := Projectile.new()
	p.kind = "vacuum"
	p.color = Color(0.65, 0.35, 1.0)
	p.size = 0.22
	p.gravity = 9.0
	return _throw(p, from, dir.normalized() * 22.0 + Vector3.UP * 2.0, on_land)


func book(from: Vector3, dir: Vector3, on_land: Callable, seek := Callable()) -> Projectile:
	var p := Projectile.new()
	p.kind = "book"
	p.book = true
	p.gravity = Skills.SCRIPTURE_GRAVITY
	if seek.is_valid():      # (where, velocity) -> the place (the world's own: w(at)) it bends to, or null
		p.homing = seek
	SkillFx.show(self, "book", [w(from)])
	return _throw(p, from, dir.normalized() * Skills.SCRIPTURE_SPEED + Vector3.UP * 3.0, on_land)


# (visual_only would drop on_impact: damage 0 and nobody of the round's within a kilometre does the same)
func _throw(p: Projectile, from: Vector3, velocity: Vector3, on_land := Callable()) -> Projectile:
	p.damage = 0
	p.visual_only = not on_land.is_valid()
	if on_land.is_valid():
		p.on_impact = func(at: Vector3): on_land.call(at - FAR)
	_fx.add_child(p)
	p.global_position = w(from)
	p.velocity = velocity
	return p


func fireball(from: Vector3, to: Vector3) -> Fire:
	var f := Fire.new()
	var secs := Vector2(to.x - from.x, to.z - from.z).length() / Skills.FIRE_THROW_SPEED
	f.from = w(from)
	f.vel = (to - from) / secs + Vector3.UP * Skills.FIRE_GRAVITY * secs / 2.0
	f.to = w(to)
	f.flight_time = secs
	f.life_time = Skills.fire_lifetime()
	_fx.add_child(f)
	return f


func cherub(from: Vector3, velocity: Vector3) -> Cherub:
	var c := Cherub.new()
	_fx.add_child(c)
	c.launch(w(from), velocity)
	return c


# The vortex, and the loose props it drags in (not `spare`: a disguised demon is moved by the clip, as by the host).
func vortex(at: Vector3, spare: Array = []) -> Vortex:
	var v := Vortex.new()
	v.ground_y = 0.0
	_fx.add_child(v)
	v.global_position = w(at)
	v.pull(_own.filter(func(p): return is_instance_valid(p) and p is Loose and not p in spare and Vortex.in_reach(p.position - at)))
	return v


# A power-up lying there; take() when somebody touches it. `id`: any number, one each.
func pickup(kind: String, at: Vector3, id := 1) -> void:
	_items.show_item(id, kind, w(at) + Vector3.UP * PowerUps.REST_HEIGHT)


func take(id := 1) -> void:
	_items.hide_item(id, true)


# ---------------------------------------------------------------- what SkillFx and the power-ups ask of whoever shows them

# A place on the stage, as the world has it (the effects' places are the world's).
func w(at: Vector3) -> Vector3:
	return at + FAR


func fx_parent() -> Node:
	return _fx


func puff_at(where: Vector3, color: Color, size: float) -> void:
	Effects.puff(_fx, where, color, size)


# Send every loose prop near there flying (as main.gd does).
func _blast_props(center: Vector3, radius: float, strength: float) -> void:
	for p in _own:
		if not is_instance_valid(p) or not p is Loose or p.has_meta("spared"):
			continue
		var flat: Vector3 = p.position - (center - FAR)
		flat.y = 0.0
		var d := flat.length()
		if d > radius:
			continue
		var power := strength * (1.0 - d / radius * 0.7)
		push(p, (flat / d if d > 0.05 else Vector3.RIGHT) * power + Vector3.UP * power * 0.4)


# One loose prop, shoved by the game's own code (knock.gd).
func push(p: Loose, how: Vector3) -> void:
	Knock.on(null, p, -1, true).hit(how)


func _shake_near(_where: Vector3, amount: float, _reach: float) -> void:
	_shake = maxf(_shake, amount)


func _play_at(stream: AudioStream, where: Vector3, pitch: float, db := 0.0) -> void:
	var asp := AudioStreamPlayer3D.new()
	asp.stream = stream
	asp.pitch_scale = pitch
	asp.volume_db = db
	asp.unit_size = 14.0
	asp.max_distance = 140.0
	_fx.add_child(asp)
	asp.global_position = where
	asp.finished.connect(asp.queue_free)
	asp.play()


func _too_low(_where: Vector3) -> void:
	pass


func _shriek(where: Vector3) -> void:
	_play_at(Sfx.game("fear"), where, 1.0, -4.0)


static func setup_buses() -> void:
	for i in BUSES.size():
		if AudioServer.get_bus_index(BUSES[i]) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, BUSES[i])
		AudioServer.set_bus_send(idx, [Sfx.BUS, Sfx.BRIGHT_BUS][i])
		AudioServer.add_bus_effect(idx, AudioEffectAmplify.new(), 0)   # (the clip's `loud`)
		var top := AudioEffectHardLimiter.new()                        # (and no bang above this)
		top.ceiling_db = -6.0
		AudioServer.add_bus_effect(idx, top, 1)


# How loud the clips are, both channels (dB): the card turns them down while the voice speaks.
static func set_volume(db: float) -> void:
	for bus: String in BUSES:
		var idx := AudioServer.get_bus_index(bus)
		if idx != -1:
			AudioServer.set_bus_volume_db(idx, db)


# (the effects bring their own players, on the game's channels: a clip's go to the clips' own)
func _on_node(n: Node) -> void:
	if n is AudioStreamPlayer3D and is_ancestor_of(n):
		_to_clips(n)
		_to_clips.call_deferred(n)   # (whoever made it may go on setting it up; one without its sound yet gets it by Sfx.put)


func _to_clips(n) -> void:
	if is_instance_valid(n):
		n.bus = Sfx.bus_for(n.stream, true)


# ---------------------------------------------------------------- the camera

# From there, looking there. With `secs` it glides over from the shot before.
func shot(from: Vector3, at: Vector3, fov := 38.0, secs := 0.0) -> void:
	_shot_from = _shot_now() if secs > 0.0 and not _shot.is_empty() else [from, at, fov]
	_shot = [from, at, fov]
	_shot_secs = secs
	_shot_k = 0.0 if secs > 0.0 else 1.0


func _shot_now() -> Array:
	var k := smoothstep(0.0, 1.0, _shot_k)
	return [_shot_from[0].lerp(_shot[0], k), _shot_from[1].lerp(_shot[1], k), lerpf(_shot_from[2], _shot[2], k)]


func _aim_camera(delta: float) -> void:
	if _shot_secs > 0.0:
		_shot_k = minf(_shot_k + delta / _shot_secs, 1.0)
	var now := _shot_now()
	_shake = maxf(_shake - delta * 1.6, 0.0)
	var s := Vector3(sin(t * 71.0), sin(t * 93.0 + 1.0), 0.0) * _shake * _shake * 0.35
	cam.fov = now[2]
	cam.position = now[0] + s
	if not cam.position.is_equal_approx(now[1]):
		cam.look_at(_stage.to_global(now[1] + s * 0.6))


# Where a place on the stage is on the clip's picture (pixels).
func on_screen(at: Vector3) -> Vector2:
	return cam.unproject_position(_stage.to_global(at))


# ---------------------------------------------------------------- the marks drawn over the clip
# Each is a Dictionary the card draws while the clip's clock is between "from" and "to". `where` is a body or a prop (it
# follows it, over its head) or a place. Keep the mark to change it (bar's "value") or to end it (mark["to"] = t).

func _mark(what: String, where, secs: float, more := {}) -> Dictionary:
	var m := {"what": what, "who": where if where is Node3D else null, "at": where if where is Vector3 else Vector3.ZERO,
			"from": t, "to": t + secs}
	m.merge(more, true)
	marks.append(m)
	return m


# A key going down by somebody's head: "skill", "jump", "throw", "melee", "forward"... A held one: secs, held = true.
func press(key: String, where, secs := 0.75, held := false) -> Dictionary:
	var m := _mark("key", where, secs, {"key": key, "held": held})
	pressed.emit(key, m)
	return m


# The key waiting by somebody's head, not pressed yet.
func wait_key(key: String, where, secs: float) -> Dictionary:
	return _mark("key", where, secs, {"key": key, "held": false, "down": false})


# A small label over somebody: "a demon". style: "demon", "angel", "plain".
func tag(where, text: String, secs := INF, style := "demon") -> Dictionary:
	return _mark("tag", where, secs, {"text": text, "style": style})


# A word that rises and fades: "-17".
func pop(where, text: String, style := "demon", secs := 1.3) -> Dictionary:
	return _mark("pop", where, secs, {"text": text, "style": style})


# How far it reaches, on the ground.
func ring(at: Vector3, radius: float, secs := 1.9) -> Dictionary:
	return _mark("ring", at, secs, {"radius": radius})


# A bar over somebody's head, 0 to 1: kind "hatred", "blessing", "health" or "breath". Change its "value" as it goes.
func bar(who: Node3D, kind: String, value := 1.0, secs := INF) -> Dictionary:
	return _mark("bar", who, secs, {"kind": kind, "value": value, "shown": value})


# Where the crosshair points (a place, or a node).
func aim(where, secs := 1.0) -> Dictionary:
	return _mark("aim", where, secs)


# How high over somebody's feet their marks sit.
static func head_of(node: Node3D) -> float:
	if node is Loose:
		return PropLib.height(node.prop_type) + 0.15
	return Bodies.BODY_HEIGHT * node.scale.y * 1.2 + 0.1
