# An angel's thrown blessing. Arcs slightly with gravity.
# Uses a ray each physics frame so fast shots can't pass through thin props.
# Online, only the host's copy can hurt anyone (the server decides every hit);
# everyone else's copy is visual_only, so a hacked client can't fake hits.
# Its look (Nov 24): every kind is its own thing (see "Looks" below): a spiky star of
# Holy Light, a wobbling Blessed Water drop, a spinning Halo Ring, a fluttering Feather,
# a bobbing Choir Note, the Holy Scripture book and the swirling Vacuum Orb, each with a
# hand-animated ribbon trail, a few trailing motes and its own impact flourish. No particles.
# Dec 8 (Ted: blessings for the outfits that warrant one): the Stained-glass Saint's rose-window medallion with
# jewel shards circling it, and the Storm Seraph's crackling ball of lightning with forked arcs jumping off it.
# Dec 9: the Prismatic Seraph's: a cut crystal full of white light in three crossed rainbow orbits (her halo's), a
# trail of light splitting into a rainbow behind it; where it lands, a little rainbow rises over a ring of colours.
extends Node3D

const Effects = preload("res://scripts/effects.gd")
const BlessingSounds = preload("res://scripts/blessing_sounds.gd")
const Sfx = preload("res://scripts/sfx.gd")
const HeraldDagger = preload("res://scripts/herald_dagger.gd")   # (the Doom Herald's: its whole look lives there, Dec 15)
const RainbowBubble = preload("res://scripts/rainbow_bubble.gd")   # (the Rainbow Keeper's soap bubble, Dec 17)
const RollingPin = preload("res://scripts/rolling_pin.gd")   # (the Sugarwing Seraph's rolling pin, Dec 17)
const HarpNote = preload("res://scripts/harp_note.gd")   # (the Harpist's lyre-shaped note, Dec 22)
const MoonCrescent = preload("res://scripts/moon_crescent.gd")   # (the Moon Priestess's crescent, Dec 22)
const CoffeeCup = preload("res://scripts/coffee_cup.gd")   # (the Night-shift Guardian's coffee, Dec 22)
const ChromeWheel = preload("res://scripts/chrome_wheel.gd")   # (Heaven's Road Captain's wheel, Dec 22)
const MirrorBall = preload("res://scripts/mirror_ball.gd")   # (the Disco Angel's mirror ball, Dec 22)
const Snowball = preload("res://scripts/snowball.gd")   # (the Snow Angel's snowball, Dec 22)
const CircuitBlock = preload("res://scripts/circuit_block.gd")   # (the Master Crafter's wired stone, Dec 23)
const SynthWave = preload("res://scripts/synth_wave.gd")   # (the Oddest Cadet's note of light, Dec 26)
const ArcSpark = preload("res://scripts/arc_spark.gd")   # (the Blessed Djinn's, Dec 31)
const SingingBolt = preload("res://scripts/singing_bolt.gd")   # (the Valkyrie's, Dec 31)

const Brush = preload("res://scripts/brush.gd")
var _free_of_brush := -1   # 1: thrown from inside a big bush, and not out of it yet (-1: not looked)
const DAMAGE := preload("res://scripts/skills.gd").BLESSING_DAMAGE
const GameRules = preload("res://scripts/game_rules.gd")
const LIFETIME := 3.0
const BOOK_RADIUS := 0.25
const PAD_BOUNCE_SPEED := 15.0   # same as a bouncy flings a player (bouncy.gd)
const MAX_PAD_BOUNCES := 3       # then it goes off wherever it lands
const PAD_KEEP_SIDEWAYS := 0.35  # how much of its sideways speed it keeps (first guess)
var color := Color(1.0, 0.9, 0.4)   # set by the thrower from its blessing type
var kind := ""                      # its blessing type (blessings.gd), or "book" / "vacuum": its look and sounds
var velocity := Vector3.ZERO
var shooter: CollisionObject3D
var visual_only := false
var damage := blessing_damage()   # (books and orbs set their own)
var gravity := 4.0
var size := 0.12
var book := false                # Holy Scripture: a spinning book instead of a glowing ball
var on_impact: Callable          # called with the hit position (vacuum orb); host/practice only
var on_claim: Callable           # joined player's own throw hit a demon ON THEIR SCREEN: (entity id, hit point)
var gate: Callable               # host: may this throw still hurt someone? (each throw hurts once)
var homing: Callable            # Holy Scripture, host/practice only: (where, velocity) -> a Vector3 to seek, or null
var on_steer: Callable          # ...and told where it went after each turn, to show everyone the same curve
var _steer_send := 0.0
var showcase := false            # the wardrobe's preview (blessing_preview.gd) moves it: no flight, hits or sounds of its own
var bounces_on_pads := false     # Vacuum Orb: a bouncy pad flings it back up instead of setting it off
var _pad_bounces := 0
var _life := LIFETIME


# What a thrown blessing does to a demon (the Custom rule "Blessing damage"; host decides, Dec 13).
static func blessing_damage() -> int:
	return roundi(DAMAGE * GameRules.f("blessing_damage"))


func _ready() -> void:
	_build_look()


func _physics_process(delta: float) -> void:
	if _potion < 0 and kind == "potion":
		_potion_pick()   # (before anything changes the launch velocity it is picked from)
	if showcase:
		return
	if book:
		rotate_object_local(Vector3.RIGHT, delta * 12.0)
	_life -= delta
	if _life <= 0.0:
		_leave_trail()
		queue_free()
		return
	if _seek(delta):
		velocity.y -= gravity * 0.15 * delta   # locked on: it flies at them instead of dropping
	else:
		velocity.y -= gravity * delta
	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)   # ignore the invisible map bounds
	if is_instance_valid(shooter):
		query.exclude = [shooter.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() and book:
		hit = _book_sweep(from, to)   # a big book: it hits anything it brushes, not just dead center
	# A big bush (brush.gd, Dec 20): it flies in, so nobody is safe inside one, but it doesn't come out the
	# far side. One thrown from inside gets out. (Flowers, grass and small plants never stop anything.)
	var space := get_world_3d().direct_space_state
	if _free_of_brush < 0:
		_free_of_brush = 1 if Brush.in_thick(space, from) else 0
	var far = Brush.way_out(space, from, to)
	if far != null and _free_of_brush == 1:
		_free_of_brush = 0
	elif far != null and (hit.is_empty() or from.distance_to(hit["position"]) > from.distance_to(far)):
		_impact_look(far, -velocity.normalized(), false)
		_impact_sound(far)
		if not visual_only and on_impact.is_valid():
			on_impact.call(far)
		_leave_trail()
		queue_free()
		return
	if hit.is_empty():
		global_position = to
		return
	var collider: Object = hit["collider"]
	# Bouncy pads (Nov 24): a one-use pad is used up by anything thrown at it (the throw goes off as
	# usual); a lasting pad flings every thrown thing back up into the air.
	if collider is Node and collider.is_in_group("bouncy_pad"):
		var pad: Node = (collider as Node).get_parent()
		if pad != null and pad.get("one_use") == true:
			if not visual_only and pad.has_method("shot"):
				pad.shot()   # (the host's / practice game's copy decides; it tells everyone)
		elif _pad_bounces < MAX_PAD_BOUNCES:
			_bounce_off_pad(hit, collider)
			return
	var hit_demon := false
	# take_hit returns true only if the hit counted (a demon, not a fellow angel).
	if not visual_only and on_impact.is_valid():
		on_impact.call(hit["position"])
	if not visual_only and collider and collider.has_method("kick"):
		collider.kick(velocity)   # the angels' alarm cherub goes skidding
	# (anybody, angels too: a demon in an angel's skin is one to this game, and the host knows better)
	if visual_only and on_claim.is_valid() and collider and collider.get("eid") != null and str(collider.get("role")) in ["angel", "demon"]:
		on_claim.call(collider.eid, hit["position"])   # the host checks it against what really happened
	# (the gate is only asked when this hit could hurt someone: asking uses the throw up, and a throw that
	# merely reached the wall behind a demon here must still be good for the thrower's own "it hit on my
	# screen" claim, which can arrive a moment later)
	if not visual_only and damage > 0 and collider and collider.has_method("take_hit") and (not gate.is_valid() or gate.call()) \
			and collider.take_hit(damage, shooter if is_instance_valid(shooter) else null):   # (they may have left meanwhile)
		hit_demon = true
		get_tree().call_group("main_game", "demon_hit_fx", hit["position"])
		get_tree().call_group("main_game", "shove_hit", collider, velocity * (2.0 if book else 1.0))
		if is_instance_valid(shooter) and shooter.has_method("confirm_hit"):
			shooter.confirm_hit()
	# (host and practice: a loose prop is shoved, and anything that hits the map itself may break a window)
	if not visual_only and collider is StaticBody3D and collider.is_in_group("prop"):
		get_tree().call_group("main_game", "_on_blessing_hit_prop", collider, velocity * (2.0 if book else 1.0), hit["position"])
	elif not visual_only and collider is StaticBody3D:
		get_tree().call_group("main_game", "_on_world_hit", collider, hit["position"])
	# A demon hit gets a red puff; anything else gets this kind's own flourish and sound,
	# and chips off whatever it hit.
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	_impact_look(hit["position"], normal, hit_demon)
	if hit_demon:
		Effects.puff(get_parent(), hit["position"], Color(0.9, 0.15, 0.1, 0.8), 1.0)
	else:
		if not (collider and collider.get("role") == "demon"):
			_impact_sound(hit["position"])
		Effects.debris(get_parent(), hit["position"], normal, Color(0.75, 0.68, 0.55), 6)
	_leave_trail()
	queue_free()


# Heat-seeking (Holy Scripture): curve toward whatever `homing` picks, a little at a time.
const SEEK_TURN := 4.0            # radians a second it can turn (first guess)
const SEEK_AFTER := 0.12          # flies straight out of the hand for this long first


func _seek(delta: float) -> bool:
	if visual_only or not homing.is_valid() or LIFETIME - _life < SEEK_AFTER:
		return false
	var target = homing.call(global_position, velocity)
	if target == null:
		return false
	var cur := velocity.normalized()
	var want: Vector3 = ((target as Vector3) - global_position).normalized()
	var angle := cur.angle_to(want)
	if angle > 0.001:
		velocity = cur.slerp(want, minf(1.0, SEEK_TURN * delta / angle)) * velocity.length()
	_steer_send -= delta
	if _steer_send <= 0.0 and on_steer.is_valid():
		_steer_send = 0.08
		on_steer.call(global_position, velocity)
	return true


# Off a bouncy pad: up as high as the pad flings players, keeping some of its
# sideways speed, and with a fresh lifetime so it comes back down before it fades.
# Every screen's copy hits the same pad the same way, so they all agree.
func _bounce_off_pad(hit: Dictionary, pad: Node) -> void:
	_pad_bounces += 1
	var n: Vector3 = hit.get("normal", Vector3.UP)
	var out := velocity.bounce(n)
	velocity = Vector3(out.x, 0.0, out.z) * PAD_KEEP_SIDEWAYS   # pads fling things UP, so most of the
	velocity.y = PAD_BOUNCE_SPEED                                # sideways speed goes (else it sails off the map)
	if pad.get_parent() and pad.get_parent().get("super_bouncy") == true:
		velocity.y *= 1.45   # (the magic pad throws it higher)
	global_position = hit["position"] + n * 0.05
	_life = LIFETIME + 1.0
	if pad.get_parent() and pad.get_parent().has_method("squish"):
		pad.get_parent().squish()
	Effects.puff(get_parent(), hit["position"], Color(0.55, 0.85, 1.0, 0.7), 0.6)


# Sweep a book-sized sphere along this frame's path; returns the same keys as a ray hit.
func _book_sweep(from: Vector3, to: Vector3) -> Dictionary:
	var sphere := SphereShape3D.new()
	sphere.radius = BOOK_RADIUS
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = sphere
	params.transform = Transform3D(Basis(), from)
	params.motion = to - from
	params.collision_mask = 1
	if is_instance_valid(shooter):
		params.exclude = [shooter.get_rid()]
	var space := get_world_3d().direct_space_state
	var frac := space.cast_motion(params)
	if frac.size() < 2 or frac[1] >= 1.0:
		return {}
	params.transform = Transform3D(Basis(), from + (to - from) * frac[1])
	params.motion = Vector3.ZERO
	var info := space.get_rest_info(params)
	if info.is_empty():
		return {}
	return {"collider": instance_from_id(info["collider_id"]), "position": info["point"]}


# It hit something that isn't a demon: this kind's impact sound where it landed (blessing_sounds.gd).
func _impact_sound(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null or kind == "":
		return
	var stream := BlessingSounds.impact(kind)
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	Sfx.put(p, stream)
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.get_tree().create_timer(maxf(stream.get_length(), 1.5) + 0.5).timeout.connect(p.queue_free)   # (in case "finished" never comes; several takes in one can't say how long they are)
	p.play()


# =====================================================================================
# Looks. Everything below is visual only: none of it touches velocity, hits or timing.
# Meshes, shaders and materials are made once and shared by every throw (_cache).
# =====================================================================================

# Per kind: ribbon width / length (m) / shader style, its second (tail) colour, how many
# trailing motes a second (at Medium; none on Low, more on High).
const LOOKS := {
	"holy_light": {"w": 0.16, "len": 3.6, "style": 1, "tail": Color(1.0, 0.55, 0.15), "motes": 40.0},
	"blessed_water": {"w": 0.2, "len": 2.6, "style": 2, "tail": Color(0.75, 0.95, 1.0), "motes": 30.0},
	"halo_ring": {"w": 0.1, "len": 3.0, "style": 0, "tail": Color(1.0, 0.5, 0.1), "motes": 18.0},
	"feather": {"w": 0.24, "len": 2.2, "style": 4, "tail": Color(0.7, 0.82, 1.0), "motes": 14.0},
	"choir": {"w": 0.34, "len": 3.0, "style": 3, "tail": Color(0.5, 0.45, 1.0), "motes": 10.0},
	"book": {"w": 0.36, "len": 2.2, "style": 0, "tail": Color(1.0, 0.65, 0.25), "motes": 12.0},
	"vacuum": {"w": 0.42, "len": 2.6, "style": 5, "tail": Color(0.35, 0.65, 1.0), "motes": 24.0},
	"sara_pixie": {"w": 0.3, "len": 3.0, "style": 6, "tail": Color(1.0, 0.72, 0.88), "motes": 36.0},
	"stained_glass": {"w": 0.3, "len": 3.0, "style": 7, "tail": Color(0.55, 0.4, 1.0), "motes": 30.0},
	"storm_bolt": {"w": 0.3, "len": 3.2, "style": 8, "tail": Color(0.35, 0.55, 1.0), "motes": 34.0},
	"holy_fire": {"w": 0.32, "len": 3.0, "style": 9, "tail": Color(0.85, 0.16, 0.06), "motes": 38.0},
	"prismatic": {"w": 0.36, "len": 3.2, "style": 10, "tail": Color(0.6, 0.4, 1.0), "motes": 34.0},
	"unicorn_horn": {"w": 0.36, "len": 3.2, "style": 11, "tail": Color(0.8, 0.7, 1.0), "motes": 30.0},
	"lantern": {"w": 0.34, "len": 2.8, "style": 12, "tail": Color(1.0, 0.5, 0.16), "motes": 22.0},
	"warden_orb": {"w": 0.3, "len": 3.0, "style": 13, "tail": Color(0.1, 0.25, 0.85), "motes": 28.0},
	"potion": {"w": 0.26, "len": 2.6, "style": 14, "tail": Color(0.93, 0.92, 1.0), "motes": 26.0},
	"acorn": {"w": 0.2, "len": 1.8, "style": 15, "tail": Color(1.0, 0.78, 0.4), "motes": 12.0},
	"herald_dagger": {"w": 0.28, "len": 2.8, "style": 16, "tail": Color(0.24, 0.1, 0.55), "motes": 20.0},
	"rainbow_bubble": {"w": 0.34, "len": 2.8, "style": 17, "tail": Color(0.75, 0.62, 1.0), "motes": 16.0},
	"rolling_pin": {"w": 0.3, "len": 2.4, "style": 18, "tail": Color(1.0, 0.74, 0.86), "motes": 18.0},
	"harp_note": {"w": 0.32, "len": 2.8, "style": 19, "tail": Color(1.0, 0.93, 0.74), "motes": 14.0},
	"moon_crescent": {"w": 0.3, "len": 2.8, "style": 20, "tail": Color(0.2, 0.24, 0.62), "motes": 18.0},
	"coffee_cup": {"w": 0.26, "len": 2.2, "style": 21, "tail": Color(0.3, 0.15, 0.07), "motes": 18.0},
	"chrome_wheel": {"w": 0.26, "len": 2.2, "style": 22, "tail": Color(0.62, 0.65, 0.7), "motes": 14.0},
	"mirror_ball": {"w": 0.34, "len": 2.6, "style": 23, "tail": Color(0.72, 0.66, 1.0), "motes": 14.0},
	"snowball": {"w": 0.26, "len": 2.4, "style": 24, "tail": Color(0.66, 0.85, 1.0), "motes": 18.0},
	"circuit_block": {"w": 0.36, "len": 2.8, "style": 25, "tail": Color(0.42, 0.02, 0.03), "motes": 18.0},
	"synth_wave": {"w": 0.4, "len": 3.0, "style": 26, "tail": Color(1.0, 0.5, 0.2), "motes": 13.0},
	"arc_spark": {"w": 0.13, "len": 2.6, "style": 27, "tail": Color(1.0, 0.36, 0.07), "motes": 26.0},
	"singing_bolt": {"w": 0.36, "len": 3.0, "style": 28, "tail": Color(0.2, 0.42, 1.0), "motes": 9.0},
	"": {"w": 0.14, "len": 2.5, "style": 0, "tail": Color(1.0, 1.0, 1.0), "motes": 0.0},
}
const TRAIL_SPACING := 0.12

static var _cache := {}

var _look: Dictionary
var _body: Node3D               # the spinning / fluttering part (a child, so the node itself never turns)
var _extras: Array[Node3D] = [] # orbiting rings / motes of the Vacuum Orb
var _ribbon: MeshInstance3D
var _rmesh: ImmediateMesh
var _hist: Array[Vector3] = []  # where it has been, newest first
var _t := 0.0
var _mote_acc := 0.0
var _last_head := Vector3.INF
var _rng := RandomNumberGenerator.new()


func _build_look() -> void:
	_look = LOOKS.get(kind if not book else "book", LOOKS[""])
	_rng.seed = 7919 + get_instance_id()   # its own generator: never touches the global one
	_t = _rng.randf() * 10.0
	_body = Node3D.new()
	add_child(_body)
	match "book" if book else kind:
		"book": _make_book()
		"holy_light": _make_holy_light()
		"blessed_water": _make_water()
		"halo_ring": _make_halo()
		"feather": _make_feather()
		"choir": _make_note()
		"vacuum": _make_vacuum()
		"sara_pixie": _make_pixie()
		"stained_glass": _make_glass()
		"storm_bolt": _make_storm()
		"holy_fire": _make_holy_fire()
		"prismatic": _make_prismatic()
		"unicorn_horn": _make_horn()
		"lantern": _make_lantern()
		"warden_orb": _make_warden_orb()
		"potion": _make_potion()
		"acorn": _make_acorn()
		"herald_dagger": HeraldDagger.make(self)
		"rainbow_bubble": RainbowBubble.make(self)
		"rolling_pin": RollingPin.make(self)
		"harp_note": HarpNote.make(self)
		"moon_crescent": MoonCrescent.make(self)
		"coffee_cup": CoffeeCup.make(self)
		"chrome_wheel": ChromeWheel.make(self)
		"mirror_ball": MirrorBall.make(self)
		"snowball": Snowball.make(self)
		"circuit_block": CircuitBlock.make(self)
		"synth_wave": SynthWave.make(self)
		"arc_spark": ArcSpark.make(self)
		"singing_bolt": SingingBolt.make(self)
		_: _make_plain()
	_add_trail()
	if Effects.quality >= 2:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 0.8
		light.omni_range = 2.5
		add_child(light)


func _mesh_child(parent: Node3D, mesh: Mesh, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _glow_sprite(parent: Node3D, c: Color, scale_m: float, alpha := 0.5, shape := 0) -> MeshInstance3D:
	var mi := _mesh_child(parent, _quad(), _sprite_mat(shape, Color(c.r, c.g, c.b, alpha), 1.4))
	mi.scale = Vector3.ONE * scale_m
	return mi


# --- Holy Light: a radiant spiky star, stretched along its flight, with a glow and a turning sparkle.
func _make_holy_light() -> void:
	_mesh_child(_body, _star_mesh(), _glow_mat("holy_core", Color(1.0, 0.97, 0.8), color, 4.0))
	_glow_sprite(self, color, 0.75, 0.55)
	_extras.append(_glow_sprite(self, Color(1.0, 1.0, 0.9), 0.9, 0.9, 1))


# --- Blessed Water: a wobbling droplet with its tail behind it (the wobble is in its shader).
func _make_water() -> void:
	var mi := _mesh_child(_body, _cached("water_mesh", func():
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 14
		s.rings = 8
		return s), _water_mat(color))
	mi.scale = Vector3.ONE * size * 1.25
	_glow_sprite(self, color, 0.6, 0.35)


# --- Halo Ring: a golden ring spinning flat like a frisbee.
func _make_halo() -> void:
	_mesh_child(_body, _halo_mesh(), _gold_mat(color))
	var inner := _glow_sprite(_body, Color(1.0, 0.95, 0.6), 0.48, 0.7, 3)
	inner.set_instance_shader_parameter("lie_flat", 1.0)
	_glow_sprite(self, color, 0.7, 0.35)


# --- Feather: a soft white feather that rocks, tumbles and flutters as it flies.
func _make_feather() -> void:
	var mi := _mesh_child(_body, _feather_mesh(), _feather_mat())
	mi.scale = Vector3.ONE * 1.45
	_glow_sprite(self, Color(0.85, 0.9, 1.0), 0.55, 0.3)


# --- Choir Note: a glowing eighth note that bobs and sways, always turned to face you.
func _make_note() -> void:
	var mi := _mesh_child(_body, _note_mesh(), _glow_mat("note", color.lightened(0.15), color, 2.2))
	mi.scale = Vector3.ONE * 1.1
	_glow_sprite(self, color, 0.75, 0.45)


# --- Holy Scripture: the red book with gold trim and glowing pages.
func _make_book() -> void:
	_mesh_child(_body, _book_mesh())
	_glow_sprite(self, Color(1.0, 0.85, 0.45), 1.0, 0.4)


# --- Vacuum Orb: a swirling banded orb with a bright core and two orbiting rings.
func _make_vacuum() -> void:
	var r := size
	var mi := _mesh_child(_body, _cached("orb_mesh", func():
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 20
		s.rings = 10
		return s), _orb_mat(color))
	mi.scale = Vector3.ONE * r
	var ring: Mesh = _cached("orb_ring", func():
		var t := TorusMesh.new()
		t.inner_radius = 1.0
		t.outer_radius = 1.12
		t.rings = 24
		t.ring_segments = 4
		return t)
	var rm := _glow_mat("orb_ring", Color(0.8, 0.6, 1.0), Color(0.7, 0.45, 1.0), 2.0)
	for i in 2:
		var holder := Node3D.new()
		add_child(holder)
		var rr := _mesh_child(holder, ring, rm)
		rr.scale = Vector3.ONE * r * (1.55 + 0.3 * i)
		_extras.append(holder)
	for i in 3:
		var m := _glow_sprite(self, Color(0.9, 0.8, 1.0), r * 0.9, 0.9, 1)
		_extras.append(m)
	_glow_sprite(self, color, r * 6.0, 0.45)


# --- Pixie Dust: a glowing spark of a fairy on two pairs of fluttering gossamer wings (the same membranes, veins and
# shimmer as the angel wings in scripts/sara/sara_angel.gd, tiny), three pastel stars circling it, and a glittering
# pastel ribbon of dust behind.
const PIXIE_COLOURS := [Color(0.86, 0.72, 1.0), Color(1.0, 0.74, 0.88), Color(0.74, 1.0, 0.9), Color(1.0, 0.92, 0.62)]


func _make_pixie() -> void:
	var core := _mesh_child(_body, _cached("pixie_core", func():
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 12
		s.rings = 6
		return s), _glow_mat("pixie_core", Color(1.0, 0.95, 1.0), Color(1.0, 0.8, 0.97), 2.2))
	core.scale = Vector3.ONE * 0.034
	_glow_sprite(self, color, 0.55, 0.45)
	_extras.append(_glow_sprite(self, Color(1.0, 0.96, 1.0), 0.34, 0.85, 1))
	var SA = load("res://scripts/sara/sara_angel.gd")
	var wing_mat: Material = SA._mat("wing", SA.WING_SHADER)
	for side in [-1.0, 1.0]:
		var piv := Node3D.new()
		_body.add_child(piv)
		for lower in [false, true]:
			var mi := _mesh_child(piv, SA._membrane(side, lower), wing_mat)
			mi.scale = Vector3.ONE * 0.2
		_extras.append(piv)
	for i in 3:
		_extras.append(_glow_sprite(self, PIXIE_COLOURS[i], 0.11, 1.0, 6))


# --- Stained-glass Saint: a little rose window, leaded, the light shining through its jewel-coloured glass, turning
# as it flies with four shards of glass (ruby, sapphire, emerald, amber) circling it, and a band of coloured light
# behind. Its glass is that outfit's (scripts/tall/glass_saint.gd), brightened to be seen at a distance.
const JEWELS := [Color("#d92c48"), Color("#2a5fd9"), Color("#1aa860"), Color("#ef8a2a")]   # glass, as seen
const JEWEL_LIGHT := [Color("#ff5c78"), Color("#5c8cff"), Color("#43e08f"), Color("#ffb347")]   # its light


func _make_glass() -> void:
	var disc := _mesh_child(_body, _rose_mesh(), _glass_mat(Color.WHITE, 0))
	disc.scale = Vector3.ONE * 0.18
	# (its glow hangs just behind the window, so it rings it with light without washing over the glass; far off,
	# where the window is a few pixels, that glow and a turning glint are what you see)
	var halo := _glow_sprite(_body, Color(1.0, 0.82, 0.88), 1.0, 0.6)
	halo.position = Vector3(0, 0, -0.07)
	var glint := _glow_sprite(_body, Color(1.0, 0.98, 0.92), 0.55, 0.75, 1)
	glint.position = Vector3(0.06, 0.06, 0.03)
	for i in 4:
		var holder := Node3D.new()
		add_child(holder)
		var sh := _mesh_child(holder, _shard_mesh(i % 3), _glass_mat(JEWELS[i], 1))
		sh.scale = Vector3.ONE * 0.055
		_extras.append(holder)
	_extras.append(glint)


# --- Storm Seraph: a crackling ball of white-blue lightning, small forked arcs jumping off it (new ones many
# times a second), a thin electric trail behind.
const STORM_ARC := Color(0.55, 0.78, 1.0)
var _arcs: MeshInstance3D
var _arc_bolts := []
var _arc_next := 0.0
var _arc_bright := 1.0


func _make_storm() -> void:
	var core := _mesh_child(_body, _cached("storm_core", func():
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 12
		s.rings = 6
		return s), _glow_mat("storm_core", Color(0.92, 0.97, 1.0), Color(0.7, 0.88, 1.0), 5.0))
	core.scale = Vector3.ONE * 0.05
	_extras.append(_glow_sprite(self, Color(0.62, 0.84, 1.0), 0.72, 1.0, 8))
	_glow_sprite(self, Color(0.4, 0.65, 1.0), 0.95, 0.42)
	_arcs = MeshInstance3D.new()
	_arcs.mesh = ImmediateMesh.new()
	_arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arcs)


# --- Rising Phoenix (Ted, Dec 8: "she looks like she would have her own blessing... some holy fire"): a white-gold
# fireball, its flames licking off it, beating a little pair of fiery wings as it flies, a ribbon of fire behind and
# embers rising off it. It bursts into a flare of flame wings where it lands.
const PHOENIX_EMBERS := [Color(1.0, 0.86, 0.4), Color(1.0, 0.58, 0.16), Color(0.95, 0.3, 0.08)]


func _make_holy_fire() -> void:
	var core := _mesh_child(_body, _cached("fire_core", func():
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 12
		sm.rings = 6
		return sm), _glow_mat("fire_core", Color(1.0, 0.96, 0.82), Color(1.0, 0.8, 0.4), 5.0))
	core.scale = Vector3.ONE * 0.06
	_extras.append(_glow_sprite(self, Color(1.0, 0.7, 0.25), 0.62, 0.95, 9))    # the fireball
	_extras.append(_glow_sprite(self, Color(1.0, 0.62, 0.2), 0.95, 0.8, 10))    # its wings
	_glow_sprite(self, Color(1.0, 0.55, 0.18), 1.05, 0.35)


# --- Prismatic Seraph (Ted, Dec 9: "When I select... the prismatic angel, it should automatically change to the
# prismatic blessing"): her halo thrown. A cut crystal full of white light, the fire in its facets flashing every colour
# as it tumbles, a four-pointed star shining out of it with a rainbow corona, three crossed rainbow orbits turning round
# it (the colour running round each ring, a glint riding each), and its light splitting into a rainbow behind it.
# The pair's one rainbow (prismatic_fiend_head.gd rainbow_code(): spectrum(t), 0 red .. 1 violet).
const PRISM_ORBIT_R := 0.2


func _make_prismatic() -> void:
	var gem := _mesh_child(_body, _gem_mesh(), _prism_mat(0))
	gem.scale = Vector3.ONE * 0.09
	_extras.append(_glow_sprite(self, Color(1.0, 0.98, 1.0), 0.64, 0.95, 11))   # [0] the star
	for i in 3:                                                                   # [1..3] the orbits
		var holder := Node3D.new()
		add_child(holder)
		var ring := _mesh_child(holder, _orbit_mesh(), _prism_mat(1))
		ring.scale = Vector3.ONE * PRISM_ORBIT_R * (1.0 + 0.09 * i)
		_extras.append(holder)
	for i in 3:                                                                   # [4..6] a glint riding each
		_extras.append(_glow_sprite(self, Color(1.0, 1.0, 1.0), 0.14, 1.0, 1))
	_glow_sprite(self, Color(0.95, 0.85, 1.0), 1.0, 0.3)


# The rainbow the Prismatic pair share, as seen (GDScript's copy of the shaders' spectrum(t)): 0 red .. 1 violet.
static func spectrum(t: float) -> Color:
	var h := clampf(t, 0.0, 1.0) * 0.8
	var f := func(o: float) -> float: return clampf(absf(fposmod(h + o, 1.0) * 6.0 - 3.0) - 1.0, 0.0, 1.0)
	return Color(f.call(0.0), f.call(2.0 / 3.0), f.call(1.0 / 3.0))


# Six colours along it (red, orange, yellow, green, blue, violet), for sparkles.
static func _prism_colours() -> Array:
	return _cached("prism_colours", func():
		var a := []
		for t in [0.0, 0.1, 0.21, 0.42, 0.78, 1.0]:
			a.append(spectrum(t))
		return a)


# --- Pegasus Maiden (Ted, Dec 11: "She could throw little horns or something?"): a little unicorn horn, pearl twisted
# with gold down its spiral groove, spinning about its length as it flies tip first, a twinkle at its tip, a flowing mane
# of pastel light behind it and pastel stars drifting down. Where it lands: a starburst, two golden hoof prints pressed
# into the surface, the horn spinning up and away, stars. Her colours (pegasus_knight.gd): pearl, gold, a pearly rainbow.
const MANE_COLOURS := [Color(0.86, 0.72, 1.0), Color(1.0, 0.74, 0.9), Color(0.68, 0.96, 0.94), Color(1.0, 0.88, 0.58)]
const HORN_LEN := 0.32


func _make_horn() -> void:
	var horn := _mesh_child(_body, _horn_mesh(), _horn_mat())
	horn.scale = Vector3.ONE * HORN_LEN
	_extras.append(_glow_sprite(self, Color(1.0, 0.97, 0.9), 0.3, 1.0, 1))   # [0] the twinkle at its tip
	_glow_sprite(self, Color(0.98, 0.88, 0.97), 0.7, 0.4)


# --- Lantern Guide (Ted: "a lantern"): his six-sided brass lantern (lantern_guide_staff.gd), thrown, swinging on its
# ring as it flies, the candle glowing warm through its glass, a haze of lantern light behind it with sparks and moths of
# light fluttering off it. Where it lands it bursts into a ring of little lantern lights spreading and floating up.
const LANTERN_WARM := Color(1.0, 0.71, 0.3)
const LANTERN_HANG := 0.13         # the ring above the lantern's middle: it swings about that


func _make_lantern() -> void:
	var piv := Node3D.new()
	piv.position = Vector3(0, LANTERN_HANG, 0)
	_body.add_child(piv)
	var lamp := Node3D.new()
	lamp.position = Vector3(0, -LANTERN_HANG, 0)
	piv.add_child(lamp)
	_mesh_child(lamp, _lantern_mesh(false), _lantern_brass_mat())
	_mesh_child(lamp, _lantern_mesh(true), _lantern_glass_mat())
	var ring := _mesh_child(lamp, _cached("lantern_ring", func():
		var t := TorusMesh.new()
		t.inner_radius = 0.016
		t.outer_radius = 0.023
		t.rings = 14
		t.ring_segments = 5
		return t), _lantern_brass_mat())
	ring.position = Vector3(0, 0.168, 0)
	ring.basis = Basis(Vector3.RIGHT, PI * 0.5)
	_extras.append(piv)                                                          # [0] the swing
	_extras.append(_glow_sprite(lamp, LANTERN_WARM, 0.75, 0.55))                 # [1] its glow, flickering
	_glow_sprite(self, Color(1.0, 0.62, 0.25), 1.15, 0.22)


# --- Veiled Warden (Ted: "his cool orb thing"): his orb (veiled_warden.gd ORB_SHADER: deep blue, a lighter swirl
# turning inside it at two depths), thrown, its halo of blue light with wisps winding round it, four motes of light
# orbiting it, a deep-blue arcane ribbon behind with two strands of light braiding along it. Where it lands: a pulse,
# rings of blue light spreading over the surface.
const WARDEN_GLOW := Color("#3f86ff")
const WARDEN_HOT := Color("#d4e8ff")
const WARDEN_R := 0.085


func _make_warden_orb() -> void:
	var orb := _mesh_child(_body, _warden_orb_mesh(), _warden_orb_mat())
	orb.scale = Vector3.ONE * WARDEN_R
	_extras.append(_glow_sprite(self, WARDEN_GLOW, 0.5, 0.95, 16))               # [0] its halo
	for i in 4:                                                                  # [1..4] the motes
		_extras.append(_glow_sprite(self, Color(0.72, 0.86, 1.0) if i % 2 == 0 else WARDEN_HOT, 0.11, 1.0, 1))
	_glow_sprite(self, Color(0.2, 0.4, 1.0), 0.95, 0.3)


# --- Alchemist (Ted, Dec 11: "little potion bottles, which are different colors, which splash appropriately on contact
# with any surface"): a corked bottle tumbling end over end, its potion sloshing inside (the liquid keeps to the bottom
# whichever way the bottle turns: POTION_SHADER), a wisp of its vapour curling behind with bubbles in it, drips and
# bubbles shed off it. Its colour (his own six potions, alchemist.gd POTION) and its bottle (round flask, cone flask,
# tall bottle) are picked from the launch velocity, which every screen is sent exactly, so everyone sees the same one.
# Where it lands it shatters: shards of glass and the cork flying, a crown of drops, the potion splashed over the
# surface as a puddle that fades, a puff of its vapour rising.
const POTIONS := [Color(0.22, 1.0, 0.45), Color(1.0, 0.3, 0.82), Color(1.0, 0.55, 0.16), Color(0.2, 0.86, 1.0),
		Color(0.66, 0.42, 1.0), Color(1.0, 0.88, 0.25)]
const POTION_CORK_Y := 0.089      # the cork's middle, above the bottle's (every bottle has the same neck)
var _potion := -1                 # which potion this throw is (POTIONS), picked on its first frame
var _potion_axis := Vector3.RIGHT # what it tumbles about


func _make_potion() -> void:
	var b := _mesh_child(_body, _potion_mesh(0), _potion_mat(0, 0))
	var cork := _mesh_child(_body, _potion_mesh(3), _potion_cork_mat())
	cork.position = Vector3(0, POTION_CORK_Y, 0)
	_extras.append(b)                                                            # [0] the bottle (shape, colour: _potion_pick)
	_extras.append(_glow_sprite(self, Color.WHITE, 0.5, 0.3))                    # [1] its glow, in its colour
	_extras.append(_glow_sprite(self, Color.WHITE, 0.17, 0.9, 1))                # [2] a glint off the glass


# Its potion (0..5) and bottle (0..2) from the launch velocity (exactly what every screen is sent): potion + 6 * bottle.
static func potion_pick(v: Vector3) -> int:
	var h := 0
	for c in [v.x, v.y, v.z]:
		h = (h * 1000003 + int(roundf(c * 100.0)) + 7919) & 0x7fffffff
	h ^= h >> 15
	h = (h * 2246822519) & 0x7fffffff
	h ^= h >> 13
	return h % 18


func _potion_pick() -> void:
	var i := potion_pick(velocity)
	_potion = i % 6
	var pc: Color = POTIONS[_potion]
	color = pc
	(_extras[0] as MeshInstance3D).mesh = _potion_mesh(i / 6)
	(_extras[0] as MeshInstance3D).material_override = _potion_mat(_potion, 0)
	(_extras[1] as MeshInstance3D).material_override = _sprite_mat(0, Color(pc.r, pc.g, pc.b, 0.3), 1.4)
	_potion_axis = Vector3(cos(i * 2.3), 0.4 * sin(i * 1.7), sin(i * 2.3)).normalized()
	for c in get_children():
		if c is OmniLight3D:
			(c as OmniLight3D).light_color = pc


# --- DJ Sqrltail_ (Ted, Dec 11: "Please add an acorn Blessing for squirrel"): a glossy acorn in its scaly cap,
# spinning end over end, a short haze of the DJ's orange behind it with a waveform pulsing to a beat in it and little
# music notes shed off it. Where it lands it bonks and splits: a cartoon bonk burst, the cap popping off, the nut in
# two halves flying apart, crumbs, a puff of dust. Meshes: _acorn_mesh; surfaces: ACORN_SHADER (_acorn_mat).
var _acorn_axis := Vector3.RIGHT


func _make_acorn() -> void:
	_mesh_child(_body, _acorn_mesh(0), _acorn_mat(0))
	_mesh_child(_body, _acorn_mesh(1), _acorn_mat(1))
	_extras.append(_glow_sprite(self, Color(1.0, 0.55, 0.15), 0.34, 0.16))   # [0] a hint of orange round it
	_acorn_axis = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1.0, 1.0)).normalized()


func _make_plain() -> void:
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	s.radial_segments = 12
	s.rings = 6
	_mesh_child(_body, s, _glow_mat("plain_" + color.to_html(), color, color, 2.0))
	_glow_sprite(self, color, size * 5.0, 0.4)


# Each frame: spin / flutter / bob the body, draw the ribbon, drop trailing motes.
func _process(delta: float) -> void:
	_t += delta
	var dir := velocity.normalized() if velocity.length() > 0.01 else Vector3.FORWARD
	var aim := _aim_basis(dir)
	match "book" if book else kind:
		"holy_light":
			var pulse := 1.0 + 0.18 * sin(_t * 31.0)
			_body.basis = (aim * Basis(Vector3.FORWARD, _t * 14.0)) * Basis.from_scale(Vector3(pulse, pulse, pulse * 1.7))
			_extras[0].set_instance_shader_parameter("spin", _t * 5.0)
		"blessed_water":
			_body.basis = aim
		"halo_ring":
			var side := Vector3(dir.z, 0.0, -dir.x).normalized() if Vector2(dir.x, dir.z).length() > 0.05 else Vector3.RIGHT
			var tilt := Basis(side, 0.3 + 0.12 * sin(_t * 7.0)) * Basis(Vector3.FORWARD, 0.15 * sin(_t * 5.0))
			_body.basis = tilt * Basis(Vector3.UP, _t * 22.0)
		"feather":
			var rock := Basis(Vector3.FORWARD, sin(_t * 9.0) * 0.8) * Basis(Vector3.RIGHT, sin(_t * 5.3) * 0.45 + 0.25)
			_body.basis = aim * rock * Basis(Vector3.UP, sin(_t * 3.1) * 0.5)
			_body.position = aim * Vector3(sin(_t * 7.0) * 0.07, cos(_t * 11.0) * 0.04, 0.0)
		"choir":
			var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
			var face := Basis()
			if cam:
				var to_cam := cam.global_position - global_position
				to_cam.y = 0.0
				if to_cam.length() > 0.01:
					face = Basis.looking_at(-to_cam.normalized(), Vector3.UP)
			_body.basis = face * Basis(Vector3.FORWARD, sin(_t * 6.0) * 0.3)
			_body.position = Vector3(0.0, sin(_t * 11.0) * 0.07, 0.0)
		"vacuum":
			_body.basis = Basis(Vector3.UP, _t * 1.7) * Basis(Vector3.RIGHT, 0.4)
			_extras[0].basis = Basis(Vector3(1, 0.3, 0).normalized(), 1.1) * Basis(Vector3.UP, _t * 4.0)
			_extras[1].basis = Basis(Vector3(-0.4, 0.2, 1).normalized(), 1.3) * Basis(Vector3.UP, -_t * 3.1)
			for i in 3:
				var a := _t * (5.0 + i * 1.3) + i * TAU / 3.0
				var orbit := Basis(Vector3(cos(i * 2.0), 1.0, sin(i * 2.0)).normalized(), a) * Vector3(size * 2.1, 0, 0)
				_extras[2 + i].position = Vector3(orbit.x, orbit.y * 0.4 + orbit.z * 0.3, orbit.z)
		"sara_pixie":
			# the wings stand up from its back in a V, out to the sides (the upper pair reaching forward), beating fast
			_body.basis = aim * Basis(Vector3.FORWARD, sin(_t * 4.0) * 0.25)
			_body.position = Vector3(0.0, sin(_t * 9.0) * 0.03, 0.0)
			var flap := 0.95 + 0.45 * sin(_t * 34.0)
			for k in 2:
				var side := -1.0 if k == 0 else 1.0
				(_extras[1 + k] as Node3D).basis = Basis(Vector3.FORWARD, -side * flap) * Basis(Vector3.RIGHT, -PI * 0.5)
			_extras[0].set_instance_shader_parameter("spin", _t * 3.0)
			for i in 3:
				var a := _t * 6.5 + i * TAU / 3.0
				_extras[3 + i].position = Vector3(cos(a) * 0.17, sin(a * 2.0 + i) * 0.05, sin(a) * 0.17)
				_extras[3 + i].set_instance_shader_parameter("spin", -_t * 4.0 + i)
		"stained_glass":
			# turned to face you (so its window reads), rocking a little and turning round its middle; the four shards
			# circle it in its own plane, tumbling
			var face := _face_cam()
			_body.basis = face * Basis(Vector3.UP, sin(_t * 4.3) * 0.45) * Basis(Vector3.RIGHT, sin(_t * 3.1) * 0.25) \
					* Basis(Vector3.BACK, _t * 5.0)
			for i in 4:
				var a := -_t * 5.5 + i * TAU / 4.0
				var h: Node3D = _extras[i]
				h.position = face * Vector3(cos(a) * 0.29, sin(a) * 0.29, sin(a * 2.0 + i) * 0.04)
				h.basis = face * Basis(Vector3(0.3, 1.0, 0.2).normalized(), _t * (7.0 + i)) * Basis(Vector3.RIGHT, sin(_t * 5.0 + i) * 0.8)
			var gl: Node3D = _extras[4]
			gl.set_instance_shader_parameter("spin", _t * 2.0)
			gl.scale = Vector3.ONE * 0.55 * (0.75 + 0.35 * pow(0.5 + 0.5 * sin(_t * 7.0), 3.0))
		"prismatic":
			# the crystal tumbles; its star turns slowly, breathing; the three orbits cross at 60 degrees from each other
			# (as her halo's), each turning in its own plane, the whole cage turning slowly round
			_body.basis = Basis(Vector3.UP, _t * 4.2) * Basis(Vector3(1, 0, 0.4).normalized(), _t * 2.3)
			var star: Node3D = _extras[0]
			star.set_instance_shader_parameter("spin", _t * 1.4)
			star.scale = Vector3.ONE * 0.64 * (0.9 + 0.12 * sin(_t * 9.0))
			var cage := Basis(Vector3.UP, _t * 1.3)
			for i in 3:
				var ax := Vector3(cos(i * TAU / 3.0), 0.0, sin(i * TAU / 3.0))
				var b := cage * Basis(ax, 1.05) * Basis(Vector3.UP, _t * (4.0 + i * 0.9) * (1.0 if i != 1 else -1.0))
				(_extras[1 + i] as Node3D).basis = b
				var r := PRISM_ORBIT_R * (1.0 + 0.09 * i) * 1.035
				(_extras[4 + i] as Node3D).position = b * Vector3(r, 0.0, 0.0)
				_extras[4 + i].set_instance_shader_parameter("spin", _t * 6.0 + i)
		"holy_fire":
			_body.basis = aim
			_extras[0].set_instance_shader_parameter("spin", sin(_t * 3.0) * 0.25)
			# the wings beat: wide and lifted on the downstroke, narrow on the up
			var beat := sin(_t * 17.0)
			(_extras[1] as Node3D).scale = Vector3(0.95 * (0.78 + 0.22 * beat), 0.95 * (0.9 - 0.1 * beat), 0.95)
			(_extras[1] as Node3D).position = Vector3(0, 0.05 * beat, 0)
		"unicorn_horn":
			# tip first, spinning fast about its length (the gold spiral running down it), a twinkle at the tip
			_body.basis = aim * Basis(Vector3.FORWARD, _t * 17.0)
			var tw: Node3D = _extras[0]
			tw.position = aim * Vector3(0, 0, -HORN_LEN * 0.52)
			tw.set_instance_shader_parameter("spin", _t * 3.0)
			tw.scale = Vector3.ONE * 0.3 * (0.8 + 0.35 * pow(0.5 + 0.5 * sin(_t * 9.0), 2.0))
		"lantern":
			# hanging upright from its ring, turned along its flight, swinging forward and back and a little sideways
			var yaw := atan2(-dir.x, -dir.z) if Vector2(dir.x, dir.z).length() > 0.05 else 0.0
			_body.basis = Basis(Vector3.UP, yaw + sin(_t * 1.7) * 0.5)
			(_extras[0] as Node3D).basis = Basis(Vector3.RIGHT, sin(_t * 7.5) * 0.55) * Basis(Vector3.FORWARD, sin(_t * 4.1) * 0.15)
			var fl := 0.9 + 0.07 * sin(_t * 23.0) + 0.05 * sin(_t * 37.0 + 1.3)
			(_extras[1] as Node3D).scale = Vector3.ONE * 0.75 * fl
		"warden_orb":
			# the orb turning slowly; its halo's wisps winding; four motes on their own tilted orbits round it
			_body.basis = Basis(Vector3.UP, _t * 2.4) * Basis(Vector3.RIGHT, 0.35)
			_extras[0].set_instance_shader_parameter("spin", _t * 0.8)
			for i in 4:
				var a := _t * (5.5 + i * 0.9) * (1.0 if i % 2 == 0 else -1.0) + i * TAU / 4.0
				var tilt := Basis(Vector3(cos(i * 1.6), 0.0, sin(i * 1.6)), 0.5 + 0.35 * i)
				var m: Node3D = _extras[1 + i]
				m.position = tilt * Vector3(cos(a), 0.0, sin(a)) * (0.16 + 0.025 * i)
				m.set_instance_shader_parameter("spin", _t * 4.0 + i)
		"potion":
			# tumbling end over end about its own tilted axis, a wobble in it; a glint flashing on the glass now and then
			if _potion < 0:
				_potion_pick()
			_body.basis = Basis(_potion_axis, _t * 10.0) * Basis(Vector3.FORWARD, sin(_t * 6.0) * 0.3)
			var gl: Node3D = _extras[2]
			gl.position = _body.basis * Vector3(0.035, 0.02, 0.0) + Vector3(0, 0, 0.02)
			gl.set_instance_shader_parameter("spin", _t * 2.0)
			gl.scale = Vector3.ONE * 0.17 * (0.35 + 0.9 * pow(0.5 + 0.5 * sin(_t * 10.0), 6.0))
		"acorn":
			# spinning end over end about its own tilted axis, wobbling a little
			_body.basis = Basis(_acorn_axis, _t * 13.0) * Basis(Vector3.FORWARD, sin(_t * 5.0) * 0.25)
		"herald_dagger":
			HeraldDagger.spin(self, dir)
		"rainbow_bubble":
			RainbowBubble.spin(self, dir)
		"rolling_pin":
			RollingPin.spin(self, dir)
		"harp_note":
			HarpNote.spin(self, dir)
		"moon_crescent":
			MoonCrescent.spin(self, dir)
		"coffee_cup":
			CoffeeCup.spin(self, dir)
		"chrome_wheel":
			ChromeWheel.spin(self, dir)
		"mirror_ball":
			MirrorBall.spin(self, dir)
		"snowball":
			Snowball.spin(self, dir)
		"circuit_block":
			CircuitBlock.spin(self, dir)
		"synth_wave":
			SynthWave.spin(self, dir)
		"arc_spark":
			ArcSpark.spin(self, dir)
		"singing_bolt":
			SingingBolt.spin(self, dir)
		"storm_bolt":
			_body.position = _rand_dir() * 0.008
			_extras[0].set_instance_shader_parameter("spin", _t * 9.0)
			_arc_next -= delta
			if _arc_next <= 0.0:
				_arc_next = _rng.randf_range(0.035, 0.07)
				_arc_bright = _rng.randf_range(0.55, 1.0)
				_arc_bolts = []
				for i in 3:
					var d := _rand_dir()
					var reach := _rng.randf_range(0.17, 0.34)
					_arc_bolts.append([Zap.bolt(_rng, d * 0.04, d * reach + _rand_dir() * 0.05, 6, 0.3, 0.35), 0.026])
			var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
			var eye := (cam.global_position - global_position) if cam else Vector3(0, 0, 5)
			Zap.draw(_arcs.mesh, _arc_mat(), _arc_bolts, eye, _arc_bright)
	_update_trail()
	_emit_motes(delta)


# Turned so its XY plane faces the camera.
func _face_cam() -> Basis:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return Basis()
	var to_cam := cam.global_position - global_position
	if to_cam.length() < 0.01:
		return Basis()
	return Basis.looking_at(-to_cam.normalized(), Vector3.UP if absf(to_cam.normalized().y) < 0.98 else Vector3.BACK)


func _aim_basis(dir: Vector3) -> Basis:
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	return Basis.looking_at(dir, up)


# --- The ribbon trail: a camera-facing strip through where it has been, rebuilt each frame.
func _add_trail() -> void:
	_rmesh = ImmediateMesh.new()
	_ribbon = MeshInstance3D.new()
	_ribbon.mesh = _rmesh
	_ribbon.top_level = true
	_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbon)
	_ribbon.global_transform = Transform3D.IDENTITY


func _update_trail() -> void:
	if _rmesh == null or not is_inside_tree():
		return
	var head := global_position
	if _hist.is_empty() or head.distance_to(_hist[0]) > TRAIL_SPACING:
		_hist.push_front(head)
	# Keep only as much path as the trail is long.
	var max_len: float = _look["len"] * (0.7 if Effects.quality == 0 else 1.0)
	var pts: Array[Vector3] = [head]
	var total := 0.0
	for p in _hist:
		var d := pts[pts.size() - 1].distance_to(p)
		if d < 0.001:
			continue
		if total + d >= max_len:
			pts.append(pts[pts.size() - 1].lerp(p, (max_len - total) / d))
			total = max_len
			break
		pts.append(p)
		total += d
	while _hist.size() > 2 and _hist.size() > pts.size() + 1:
		_hist.pop_back()
	_rmesh.clear_surfaces()
	if pts.size() < 2 or total < 0.05:
		return
	var cam := get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam else head + Vector3(0, 5, 5)
	var w: float = _look["w"]
	_rmesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _ribbon_mat())
	var along := 0.0
	for i in pts.size():
		if i > 0:
			along += pts[i].distance_to(pts[i - 1])
		var seg := (pts[maxi(i - 1, 0)] - pts[mini(i + 1, pts.size() - 1)])
		var side := seg.cross(eye - pts[i])
		side = side.normalized() if side.length() > 0.0001 else Vector3.UP
		var t := along / total
		var half := w * 0.5 * (1.0 - 0.55 * t)
		_rmesh.surface_set_uv(Vector2(t, 0.0))
		_rmesh.surface_add_vertex(pts[i] + side * half)
		_rmesh.surface_set_uv(Vector2(t, 1.0))
		_rmesh.surface_add_vertex(pts[i] - side * half)
	_rmesh.surface_end()


# It's gone: its last ribbon stays a moment and fades instead of blinking out.
func _leave_trail() -> void:
	var parent := get_parent()
	if _ribbon == null or parent == null or not is_inside_tree():
		return
	_update_trail()
	var r := _ribbon
	_ribbon = null
	_rmesh = null
	r.reparent(parent)
	var tw := r.create_tween()
	tw.tween_method(func(f: float): r.set_instance_shader_parameter("fade", f), 1.0, 0.0, 0.18)
	tw.tween_callback(r.queue_free)


# --- Trailing motes: sparkles, drips, glints, down, little notes...
func _emit_motes(delta: float) -> void:
	var head := global_position
	var prev := _last_head
	_last_head = head
	if Effects.quality == 0 or prev == Vector3.INF or get_parent() == null:
		return
	_mote_acc += delta * float(_look["motes"]) * (1.6 if Effects.quality >= 2 else 1.0)
	var n := 0
	while _mote_acc >= 1.0 and n < 4:
		_mote_acc -= 1.0
		n += 1
		_trail_mote(prev.lerp(head, _rng.randf()))
	_mote_acc = minf(_mote_acc, 1.0)


func _rand_dir() -> Vector3:
	var v := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


func _trail_mote(p: Vector3) -> void:
	var parent := get_parent()
	var q := _quad()
	var jit := _rand_dir() * 0.06
	match "book" if book else kind:
		"holy_light":
			_fly(parent, q, _sprite_mat(1, Color(1.0, 0.97, 0.75, 1.0), 2.0), p + jit * 2.0, {
				"vel": _rand_dir() * 0.5, "life": 0.4, "s0": _rng.randf_range(0.12, 0.24), "s1": 0.02, "spin": 6.0})
		"blessed_water":
			_fly(parent, q, _sprite_mat(4, Color(0.75, 0.9, 1.0, 0.9), 1.3), p + jit, {
				"vel": _rand_dir() * 0.6 + velocity * 0.04, "grav": 9.0, "life": 0.45, "s0": _rng.randf_range(0.06, 0.11), "s1": 0.03})
		"halo_ring":
			_fly(parent, q, _sprite_mat(1, Color(1.0, 0.85, 0.4, 1.0), 2.0), p + jit, {
				"vel": _rand_dir() * 0.3, "life": 0.3, "s0": 0.14, "s1": 0.0, "spin": -4.0})
		"feather":
			_fly(parent, q, _sprite_mat(0, Color(1.0, 1.0, 1.0, 0.8), 1.2), p + jit * 2.0, {
				"vel": _rand_dir() * 0.25, "grav": 0.6, "drag": 2.0, "life": 0.8, "s0": 0.07, "s1": 0.14, "sway": 0.08})
		"choir":
			_fly(parent, q, _sprite_mat(2, Color(color.r, color.g, color.b, 1.0), 1.6), p + jit, {
				"vel": Vector3(0, 0.9, 0) + _rand_dir() * 0.25, "life": 0.9, "s0": 0.2, "s1": 0.28, "sway": 0.12,
				"spin": _rng.randf_range(-0.6, 0.6), "spin0": _rng.randf_range(-0.35, 0.35)})
		"book":
			_fly(parent, q, _sprite_mat(1, Color(1.0, 0.85, 0.5, 1.0), 1.8), p + jit * 3.0, {
				"vel": _rand_dir() * 0.4, "life": 0.45, "s0": 0.16, "s1": 0.02, "spin": 3.0})
		"vacuum":
			var off := _rand_dir() * size * 2.0
			_fly(parent, q, _sprite_mat(0, Color(0.85, 0.7, 1.0, 0.9), 1.8), p + off, {
				"vel": -off * 2.5, "life": 0.35, "s0": 0.12, "s1": 0.03})
		"sara_pixie":
			# glitter drifting down behind it: sparkles and the odd little star, in pastels
			var pc: Color = PIXIE_COLOURS[_rng.randi() % PIXIE_COLOURS.size()]
			var star := _rng.randf() < 0.35
			_fly(parent, q, _sprite_mat(6 if star else 1, pc, 1.8), p + jit * 2.5, {
				"vel": _rand_dir() * 0.35 + Vector3(0, -0.15, 0), "grav": 0.9, "drag": 1.5, "life": _rng.randf_range(0.6, 1.0),
				"s0": _rng.randf_range(0.07, 0.12) * (1.4 if star else 1.0), "s1": 0.02, "sway": 0.05, "spin": _rng.randf_range(-4.0, 4.0)})
		"stained_glass":
			# motes of coloured light, as if shone through its panes, drifting down behind it
			var jc: Color = JEWEL_LIGHT[_rng.randi() % 4]
			var spark := _rng.randf() < 0.3
			_fly(parent, q, _sprite_mat(1 if spark else 0, jc, 2.2), p + jit * 2.5, {
				"vel": _rand_dir() * 0.3 + Vector3(0, -0.1, 0), "grav": 0.5, "drag": 2.0, "life": _rng.randf_range(0.55, 0.85),
				"s0": _rng.randf_range(0.1, 0.16) * (1.3 if spark else 1.0), "s1": 0.02, "sway": 0.04, "spin": _rng.randf_range(-3.0, 3.0)})
		"holy_fire":
			# embers rising off it as it goes, gold to crimson, the odd bright spark
			var ec: Color = PHOENIX_EMBERS[_rng.randi() % 3]
			var spark := _rng.randf() < 0.3
			_fly(parent, q, _sprite_mat(1 if spark else 0, ec, 2.2), p + jit * 2.0, {
				"vel": _rand_dir() * 0.35 + Vector3(0, 0.7, 0), "grav": -0.6, "drag": 1.8, "life": _rng.randf_range(0.5, 0.85),
				"s0": _rng.randf_range(0.09, 0.15) * (1.2 if spark else 1.0), "s1": 0.02, "sway": 0.05, "spin": _rng.randf_range(-3.0, 3.0)})
		"prismatic":
			# sparkles of every colour of the rainbow drifting down behind it, now and then a tiny chip of crystal
			if _rng.randf() < 0.14:
				_fly(parent, _gem_mesh(), _prism_mat(0), p + jit, {
					"vel": _rand_dir() * 0.6, "grav": 3.5, "life": _rng.randf_range(0.5, 0.7), "s0": _rng.randf_range(0.018, 0.026),
					"solid": true, "rot": _rand_dir() * 12.0, "basis": Basis.from_euler(_rand_dir() * 3.0)})
			else:
				var pc: Color = _prism_colours()[_rng.randi() % 6]
				_fly(parent, q, _sprite_mat(1 if _rng.randf() < 0.6 else 0, pc, 2.2), p + jit * 2.5, {
					"vel": _rand_dir() * 0.35 + Vector3(0, -0.1, 0), "grav": 0.5, "drag": 2.0, "life": _rng.randf_range(0.5, 0.85),
					"s0": _rng.randf_range(0.1, 0.16), "s1": 0.02, "sway": 0.04, "spin": _rng.randf_range(-3.0, 3.0)})
		"unicorn_horn":
			# little pastel stars and golden twinkles shaken out of its mane, drifting down
			var star := _rng.randf() < 0.5
			var mc: Color = MANE_COLOURS[_rng.randi() % 4] if star else Color(1.0, 0.9, 0.6)
			_fly(parent, q, _sprite_mat(6 if star else 1, mc, 2.0), p + jit * 2.5, {
				"vel": _rand_dir() * 0.3 + Vector3(0, -0.12, 0), "grav": 0.7, "drag": 1.8, "life": _rng.randf_range(0.6, 0.95),
				"s0": _rng.randf_range(0.08, 0.13) * (1.3 if star else 1.0), "s1": 0.02, "sway": 0.05, "spin": _rng.randf_range(-4.0, 4.0)})
		"lantern":
			# moths of light fluttering off it and lingering, and warm sparks rising
			if _rng.randf() < 0.4:
				_fly(parent, q, _sprite_mat(15, Color(1.0, 0.86, 0.55, 1.0), 2.0), p + jit * 2.0, {
					"vel": _rand_dir() * 0.4 + Vector3(0, 0.25, 0), "drag": 1.5, "life": _rng.randf_range(0.8, 1.2),
					"s0": _rng.randf_range(0.11, 0.15), "s1": 0.08, "sway": 0.12, "spin": _rng.randf_range(-0.6, 0.6)})
			else:
				_fly(parent, q, _sprite_mat(1 if _rng.randf() < 0.5 else 0, Color(1.0, 0.72, 0.32, 1.0), 2.3), p + jit * 2.0, {
					"vel": _rand_dir() * 0.3 + Vector3(0, 0.6, 0), "grav": -0.4, "drag": 1.8, "life": _rng.randf_range(0.45, 0.75),
					"s0": _rng.randf_range(0.08, 0.13), "s1": 0.02, "sway": 0.04, "spin": _rng.randf_range(-3.0, 3.0)})
		"warden_orb":
			# motes of blue light shed off it, drifting and dimming
			var pale := _rng.randf() < 0.35
			_fly(parent, q, _sprite_mat(1 if pale else 0, WARDEN_HOT if pale else Color(0.3, 0.55, 1.0, 1.0), 2.2), p + jit * 2.0, {
				"vel": _rand_dir() * 0.4, "drag": 2.0, "life": _rng.randf_range(0.5, 0.8),
				"s0": _rng.randf_range(0.09, 0.14), "s1": 0.02, "sway": 0.05, "spin": _rng.randf_range(-3.0, 3.0)})
		"potion":
			# drips of the potion falling off it, little bubbles of it drifting, the odd glint
			var pc: Color = POTIONS[maxi(_potion, 0)]
			var r := _rng.randf()
			if r < 0.45:
				_fly(parent, q, _sprite_mat(4, Color(pc.r, pc.g, pc.b, 0.95), 1.5), p + jit, {
					"vel": _rand_dir() * 0.3 + velocity * 0.03, "grav": 9.0, "life": _rng.randf_range(0.35, 0.55),
					"s0": _rng.randf_range(0.06, 0.1), "s1": 0.04})
			elif r < 0.72:
				_fly(parent, q, _sprite_mat(3, Color(pc.r * 0.5 + 0.5, pc.g * 0.5 + 0.5, pc.b * 0.5 + 0.5, 0.9), 1.6), p + jit * 2.0, {
					"vel": _rand_dir() * 0.25 + Vector3(0, 0.35, 0), "drag": 1.6, "life": _rng.randf_range(0.5, 0.8),
					"s0": _rng.randf_range(0.04, 0.07), "s1": 0.08, "sway": 0.05})
			else:
				_fly(parent, q, _sprite_mat(1, Color(1.0, 1.0, 1.0, 1.0), 2.0), p + jit, {
					"vel": _rand_dir() * 0.3, "life": 0.3, "s0": 0.1, "s1": 0.02, "spin": 4.0})
		"acorn":
			# tiny music notes bobbing up off it (orange, the odd white one), now and then a warm speck
			if _rng.randf() < 0.7:
				var nc := Color(1.0, 0.95, 0.85, 1.0) if _rng.randf() < 0.3 else Color(1.0, 0.55, 0.14, 1.0)
				_fly(parent, q, _sprite_mat(2, nc, 1.5), p + jit * 2.0, {
					"vel": _rand_dir() * 0.2 + Vector3(0, 0.45, 0), "drag": 1.6, "life": _rng.randf_range(0.55, 0.8),
					"s0": _rng.randf_range(0.07, 0.1), "s1": 0.05, "sway": 0.05, "spin": _rng.randf_range(-0.8, 0.8)})
			else:
				_fly(parent, q, _sprite_mat(0, Color(1.0, 0.62, 0.22, 1.0), 1.8), p + jit, {
					"vel": _rand_dir() * 0.25, "drag": 1.5, "life": 0.4, "s0": 0.07, "s1": 0.02})
		"herald_dagger":
			HeraldDagger.mote(self, parent, p)
		"rainbow_bubble":
			RainbowBubble.mote(self, parent, p)
		"rolling_pin":
			RollingPin.mote(self, parent, p)
		"harp_note":
			HarpNote.mote(self, parent, p)
		"moon_crescent":
			MoonCrescent.mote(self, parent, p)
		"coffee_cup":
			CoffeeCup.mote(self, parent, p)
		"chrome_wheel":
			ChromeWheel.mote(self, parent, p)
		"mirror_ball":
			MirrorBall.mote(self, parent, p)
		"snowball":
			Snowball.mote(self, parent, p)
		"circuit_block":
			CircuitBlock.mote(self, parent, p)
		"synth_wave":
			SynthWave.mote(self, parent, p)
		"arc_spark":
			ArcSpark.mote(self, parent, p)
		"singing_bolt":
			SingingBolt.mote(self, parent, p)
		"storm_bolt":
			# sparks spitting off it, a few dropping away
			var fall := _rng.randf() < 0.3
			_fly(parent, q, _sprite_mat(1, Color(0.78, 0.9, 1.0, 1.0), 2.4), p + jit, {
				"vel": _rand_dir() * (0.8 if fall else 1.6), "grav": 7.0 if fall else 0.0, "drag": 0.0 if fall else 4.0,
				"life": _rng.randf_range(0.14, 0.26) * (1.6 if fall else 1.0), "s0": _rng.randf_range(0.1, 0.16), "s1": 0.01,
				"spin": _rng.randf_range(-8.0, 8.0)})


# One short-lived bit: flies from `pos` with velocity, gravity and drag, grows or shrinks,
# fades (sprites) or shrinks away (solid bits), may spin and sway. Freed when done.
# opts: vel, grav, drag, life, s0, s1, spin (rad/s), sway (m), rot (Vector3 rad/s, solid bits),
#       basis (starting turn), solid (no alpha: shrink out at the end instead),
#       plain (a _plain_mat sprite: its fade and turn go into its own transform), par ([from, to] over its life, plain only).
static func _fly(parent: Node, mesh: Mesh, mat: Material, pos: Vector3, opts: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var vel: Vector3 = opts.get("vel", Vector3.ZERO)
	var grav: float = opts.get("grav", 0.0)
	var drag: float = opts.get("drag", 0.0)
	var life: float = opts.get("life", 0.5)
	var s0: float = opts.get("s0", 0.2)
	var s1: float = opts.get("s1", s0)
	var spin: float = opts.get("spin", 0.0)
	var sway: float = opts.get("sway", 0.0)
	var rot: Vector3 = opts.get("rot", Vector3.ZERO)
	var b0: Basis = opts.get("basis", Basis())
	var solid: bool = opts.get("solid", false)
	var plain: bool = opts.get("plain", false)
	var par: Array = opts.get("par", [1.0, 1.0])
	var phase := fmod(pos.x * 13.1 + pos.z * 7.7, TAU)
	var spin0: float = opts.get("spin0", phase)
	mi.global_position = pos
	mi.basis = b0.scaled(Vector3.ONE * maxf(s0, 0.001))
	var step := func(t: float) -> void:
		var tt := t * life
		var travel := vel * tt if drag <= 0.0 else vel * (1.0 - exp(-drag * tt)) / drag
		var p := pos + travel + Vector3.DOWN * (0.5 * grav * tt * tt)
		if sway > 0.0:
			p += Vector3(sin(tt * 7.0 + phase), 0.0, cos(tt * 5.0 + phase)) * sway
		var s := lerpf(s0, s1, t)
		if plain:
			mi.global_transform = Transform3D(_plain_basis(b0, maxf(s, 0.001), spin * tt + spin0, 1.0 - t * t,
					lerpf(par[0], par[1], t)), p)
			return
		if solid:
			s *= 1.0 - smoothstep(0.75, 1.0, t)
		else:
			mi.set_instance_shader_parameter("fade", 1.0 - t * t)
			if spin != 0.0:
				mi.set_instance_shader_parameter("spin", spin * tt + spin0)
		var b := b0
		if rot != Vector3.ZERO:
			b = Basis.from_euler(rot * tt) * b0
		mi.global_transform = Transform3D(b.scaled(Vector3.ONE * maxf(s, 0.001)), p)
	if plain:
		step.call(0.0)
	elif not solid:
		mi.set_instance_shader_parameter("fade", 1.0)
	var tw := mi.create_tween()
	tw.tween_method(step, 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)
	return mi


# --- Where it lands: each kind's flourish (a demon hit gets a smaller one under the red puff).
func _impact_look(pos: Vector3, normal: Vector3, on_demon: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var k := "book" if book else kind
	var q := _quad()
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var at := pos + n * 0.05
	var flat := _flat_basis(n)
	var count := (1.0 if Effects.quality == 1 else (1.6 if Effects.quality >= 2 else 0.45)) * (0.6 if on_demon else 1.0)
	match k:
		"holy_light":
			_fly(parent, q, _sprite_mat(5, Color(1.0, 0.95, 0.65, 1.0), 2.2), at, {"life": 0.35, "s0": 0.4, "s1": 2.6, "spin": 0.8})
			_fly(parent, q, _sprite_mat(0, Color(1.0, 1.0, 0.9, 1.0), 2.5), at, {"life": 0.2, "s0": 1.4, "s1": 0.3})
			for i in int(10 * count):
				_fly(parent, q, _sprite_mat(1, Color(1.0, 0.95, 0.7, 1.0), 2.0), at, {
					"vel": (_rand_dir() + n).normalized() * _rng.randf_range(2.0, 4.5), "grav": 2.0, "drag": 2.5,
					"life": _rng.randf_range(0.35, 0.6), "s0": 0.22, "s1": 0.03, "spin": 5.0})
		"blessed_water":
			_fly(parent, q, _sprite_mat(3, Color(0.7, 0.9, 1.0, 0.9), 1.4, false), at, {
				"basis": flat, "life": 0.45, "s0": 0.2, "s1": 1.8})
			_fly(parent, q, _sprite_mat(3, Color(0.85, 0.95, 1.0, 0.7), 1.4, false), at, {
				"basis": flat, "life": 0.6, "s0": 0.1, "s1": 1.1})
			for i in int(12 * count):
				var d := (_rand_dir() * 0.7 + n).normalized()
				_fly(parent, q, _sprite_mat(4, Color(0.7, 0.88, 1.0, 0.95), 1.3), at, {
					"vel": d * _rng.randf_range(2.0, 4.0), "grav": 11.0, "life": _rng.randf_range(0.4, 0.6),
					"s0": _rng.randf_range(0.08, 0.14), "s1": 0.05})
		"halo_ring":
			# The ring clatters off the surface, wobbling, then winks out; a gold ring pulse under it.
			var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized().rotated(n, _rng.randf() * TAU)
			_fly(parent, _halo_mesh(), _gold_mat(color), at + n * 0.1, {
				"vel": n * 2.6 + side * 1.4, "grav": 9.0, "life": 0.6, "s0": 1.0, "s1": 0.9, "solid": true,
				"rot": Vector3(_rng.randf_range(8, 14), _rng.randf_range(10, 20), _rng.randf_range(-6, 6)),
				"basis": Basis(flat.x, n, flat.x.cross(n))})
			_fly(parent, q, _sprite_mat(3, Color(1.0, 0.85, 0.35, 0.9), 1.8, false), at, {"basis": flat, "life": 0.3, "s0": 0.3, "s1": 1.3})
			for i in int(6 * count):
				_fly(parent, q, _sprite_mat(1, Color(1.0, 0.9, 0.5, 1.0), 2.0), at, {
					"vel": (_rand_dir() + n).normalized() * 2.5, "drag": 3.0, "life": 0.35, "s0": 0.2, "s1": 0.0, "spin": 4.0})
		"feather":
			_fly(parent, q, _sprite_mat(0, Color(1.0, 1.0, 1.0, 0.8), 1.2), at, {"life": 0.3, "s0": 0.3, "s1": 1.1})
			for i in int(6 * count):
				var d := (_rand_dir() + n * 0.8).normalized()
				_fly(parent, _feather_mesh(), _feather_mat(), at, {
					"vel": d * _rng.randf_range(1.5, 3.0), "grav": 1.2, "drag": 2.5, "life": _rng.randf_range(0.9, 1.3),
					"s0": 0.45, "s1": 0.35, "solid": true, "sway": 0.12,
					"rot": Vector3(_rng.randf_range(-3, 3), _rng.randf_range(-4, 4), _rng.randf_range(-3, 3)),
					"basis": Basis.from_euler(_rand_dir() * 3.0)})
			for i in int(6 * count):
				_fly(parent, q, _sprite_mat(0, Color(1.0, 1.0, 1.0, 0.8), 1.2), at, {
					"vel": _rand_dir() * 1.2, "grav": 0.4, "drag": 2.0, "life": 0.8, "s0": 0.08, "s1": 0.16, "sway": 0.06})
		"choir":
			_fly(parent, q, _sprite_mat(3, Color(color.r, color.g, color.b, 0.9), 1.8), at, {"life": 0.35, "s0": 0.3, "s1": 1.6})
			for i in int(6 * count):
				var a := (float(i) / maxf(6.0 * count, 1.0) - 0.5) * 2.2
				_fly(parent, q, _sprite_mat(2, Color(color.r, color.g, color.b, 1.0), 1.7), at, {
					"vel": Vector3(sin(a) * 1.4, 1.6 + _rng.randf() * 0.8, cos(a * 1.7) * 0.8), "drag": 1.2,
					"life": _rng.randf_range(0.8, 1.1), "s0": 0.15, "s1": 0.32, "sway": 0.1, "spin": _rng.randf_range(-0.8, 0.8),
					"spin0": _rng.randf_range(-0.4, 0.4)})
		"book":
			_fly(parent, q, _sprite_mat(5, Color(1.0, 0.85, 0.45, 1.0), 2.0), at, {"life": 0.3, "s0": 0.5, "s1": 2.0, "spin": -0.6})
			for i in int(7 * count):
				_fly(parent, _page_mesh(), _page_mat(), at, {
					"vel": (_rand_dir() + n).normalized() * _rng.randf_range(1.5, 3.2), "grav": 2.0, "drag": 1.8,
					"life": _rng.randf_range(0.8, 1.2), "s0": 1.0, "s1": 0.8, "solid": true, "sway": 0.1,
					"rot": Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6), _rng.randf_range(-6, 6))})
		"vacuum":
			_fly(parent, q, _sprite_mat(3, Color(0.8, 0.6, 1.0, 1.0), 2.2), at, {"life": 0.3, "s0": 2.4, "s1": 0.1})
			_fly(parent, q, _sprite_mat(0, Color(0.95, 0.85, 1.0, 1.0), 2.5), at, {"life": 0.3, "s0": 0.3, "s1": 1.6})
			for i in int(10 * count):
				var off := _rand_dir() * 1.4
				_fly(parent, q, _sprite_mat(1, Color(0.85, 0.7, 1.0, 1.0), 2.0), at + off, {
					"vel": -off * 3.0, "life": 0.33, "s0": 0.2, "s1": 0.05, "spin": 6.0})
		"sara_pixie":
			# a soft lilac ring and a twinkle, then a puff of pastel stars and glitter that floats up and drifts down
			# (lifted off the surface a little: a face-on sprite at the very spot is half buried in a floor)
			_fly(parent, q, _sprite_mat(3, Color(0.86, 0.72, 1.0, 0.9), 1.8), at + n * 0.3, {"life": 0.4, "s0": 0.3, "s1": 1.8})
			_fly(parent, q, _sprite_mat(5, Color(1.0, 0.88, 0.96, 1.0), 2.0), at + n * 0.3, {"life": 0.3, "s0": 0.4, "s1": 1.5, "spin": 0.7})
			for i in int(14 * count):
				var pc: Color = PIXIE_COLOURS[i % PIXIE_COLOURS.size()]
				var d := (_rand_dir() * 0.8 + n).normalized()
				_fly(parent, q, _sprite_mat(6 if i % 2 == 0 else 1, pc, 1.9), at, {
					"vel": d * _rng.randf_range(1.6, 3.2), "grav": 1.6, "drag": 2.2, "life": _rng.randf_range(0.9, 1.4),
					"s0": _rng.randf_range(0.12, 0.2), "s1": 0.03, "sway": 0.1, "spin": _rng.randf_range(-5.0, 5.0)})
		"stained_glass":
			# it bursts into tinkling coloured shards, and a soft flash of rainbow-tinted light (lifted off the surface:
			# a face-on sprite at the very spot is half buried in a floor)
			_fly(parent, q, _sprite_mat(7, Color(1.0, 1.0, 1.0, 0.75), 1.6), at + n * 0.5, {"life": 0.3, "s0": 0.35, "s1": 1.25, "spin": 0.5})
			_fly(parent, q, _sprite_mat(0, Color(1.0, 0.96, 0.92, 1.0), 2.3), at + n * 0.3, {"life": 0.16, "s0": 0.9, "s1": 0.25})
			for i in int(12 * count):
				var d := (_rand_dir() * 0.85 + n).normalized()
				_fly(parent, _shard_mesh(i % 3), _glass_mat(JEWELS[i % 4], 1), at + n * 0.05, {
					"vel": d * _rng.randf_range(1.8, 3.6), "grav": 9.0, "life": _rng.randf_range(0.6, 0.95),
					"s0": _rng.randf_range(0.035, 0.06), "solid": true,
					"rot": Vector3(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14), _rng.randf_range(-14, 14)),
					"basis": Basis.from_euler(_rand_dir() * 3.0)})
			for i in int(10 * count):
				_fly(parent, q, _sprite_mat(1 if i % 2 == 0 else 0, JEWEL_LIGHT[i % 4], 2.2), at + n * 0.1, {
					"vel": (_rand_dir() + n).normalized() * _rng.randf_range(1.2, 2.6), "grav": 1.5, "drag": 2.5,
					"life": _rng.randf_range(0.45, 0.8), "s0": _rng.randf_range(0.12, 0.2), "s1": 0.02, "spin": _rng.randf_range(-5.0, 5.0)})
		"holy_fire":
			# a white-gold flash, a ring of fire spreading over the surface, a pair of flame wings flaring open and fading
			# upward, tongues of flame and embers rising from the spot (wings and flash lifted off the surface: a face-on
			# sprite at the very spot is half buried in a floor)
			_fly(parent, q, _sprite_mat(0, Color(1.0, 0.95, 0.8, 1.0), 2.4), at + n * 0.35, {"life": 0.16, "s0": 1.0, "s1": 0.3})
			_fly(parent, q, _sprite_mat(10, Color(1.0, 0.66, 0.22, 1.0), 2.2), at + n * 0.5 + Vector3(0, 0.15, 0), {
				"vel": Vector3(0, 0.9, 0), "drag": 2.0, "life": 0.55, "s0": 0.5, "s1": 2.1})
			_fly(parent, q, _sprite_mat(9, Color(1.0, 0.7, 0.25, 1.0), 2.2), at + n * 0.3, {"life": 0.35, "s0": 0.5, "s1": 1.3, "spin": 0.4})
			_fly(parent, q, _sprite_mat(3, Color(1.0, 0.5, 0.15, 0.9), 2.0, false), at, {"basis": flat, "life": 0.4, "s0": 0.3, "s1": 1.9})
			for i in int(5 * count):
				_fly(parent, q, _sprite_mat(9, PHOENIX_EMBERS[i % 2], 2.0), at + n * 0.1 + _rand_dir() * 0.15, {
					"vel": (n * 0.5 + Vector3(0, 1.0, 0) + _rand_dir() * 0.5).normalized() * _rng.randf_range(0.9, 1.8),
					"grav": -0.5, "drag": 2.2, "life": _rng.randf_range(0.35, 0.6), "s0": _rng.randf_range(0.3, 0.45), "s1": 0.08})
			for i in int(12 * count):
				_fly(parent, q, _sprite_mat(1 if i % 3 == 0 else 0, PHOENIX_EMBERS[i % 3], 2.3), at + n * 0.05, {
					"vel": (_rand_dir() + n * 0.8 + Vector3(0, 0.6, 0)).normalized() * _rng.randf_range(1.5, 3.2), "grav": -0.4,
					"drag": 2.4, "life": _rng.randf_range(0.6, 1.0), "s0": _rng.randf_range(0.1, 0.17), "s1": 0.02,
					"sway": 0.06, "spin": _rng.randf_range(-5.0, 5.0)})
		"prismatic":
			# a white flash and a star of light, a ring of the rainbow spreading over the surface, a little rainbow rising
			# over the spot and fading as it lifts, chips of crystal flying, sparkles of every colour (flash, star and bow
			# lifted off the surface: a face-on sprite at the very spot is half buried in a floor)
			var pcs := _prism_colours()
			_fly(parent, q, _sprite_mat(0, Color(1.0, 0.98, 1.0, 1.0), 2.5), at + n * 0.35, {"life": 0.16, "s0": 1.1, "s1": 0.3})
			_fly(parent, q, _sprite_mat(11, Color(1.0, 1.0, 1.0, 1.0), 2.0), at + n * 0.4, {"life": 0.42, "s0": 0.5, "s1": 2.0, "spin": 0.6})
			_fly(parent, q, _sprite_mat(12, Color(1.0, 1.0, 1.0, 0.95), 1.6, false), at, {"basis": flat, "life": 0.55, "s0": 0.3, "s1": 2.3})
			_fly(parent, q, _sprite_mat(13, Color(1.0, 1.0, 1.0, 1.0), 1.6), at + n * 0.3 + Vector3(0, 0.2, 0), {
				"vel": Vector3(0, 0.9, 0), "drag": 1.6, "life": 0.85, "s0": 0.6, "s1": 1.9})
			for i in int(10 * count):
				var d := (_rand_dir() * 0.85 + n).normalized()
				_fly(parent, _gem_mesh(), _prism_mat(0), at + n * 0.05, {
					"vel": d * _rng.randf_range(1.8, 3.6), "grav": 9.0, "life": _rng.randf_range(0.6, 0.95),
					"s0": _rng.randf_range(0.024, 0.04), "solid": true,
					"rot": Vector3(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14), _rng.randf_range(-14, 14)),
					"basis": Basis.from_euler(_rand_dir() * 3.0)})
			for i in int(14 * count):
				_fly(parent, q, _sprite_mat(1 if i % 2 == 0 else 0, pcs[i % 6], 2.2), at + n * 0.1, {
					"vel": (_rand_dir() + n).normalized() * _rng.randf_range(1.2, 2.8), "grav": 1.5, "drag": 2.5,
					"life": _rng.randf_range(0.5, 0.9), "s0": _rng.randf_range(0.12, 0.2), "s1": 0.02, "spin": _rng.randf_range(-5.0, 5.0)})
		"unicorn_horn":
			# a pearly flash and a starburst, a ring of her pastel light over the surface, two golden hoof prints pressed
			# into it (a stamp and its pair), the horn spinning up and away, pastel stars bursting out (flash and burst
			# lifted off the surface: a face-on sprite at the very spot is half buried in a floor)
			_fly(parent, q, _sprite_mat(0, Color(1.0, 0.97, 0.98, 1.0), 2.4), at + n * 0.35, {"life": 0.16, "s0": 1.0, "s1": 0.3})
			_fly(parent, q, _sprite_mat(5, Color(1.0, 0.9, 0.62, 1.0), 2.2), at + n * 0.4, {"life": 0.4, "s0": 0.4, "s1": 2.3, "spin": 0.7})
			_fly(parent, q, _sprite_mat(3, Color(0.88, 0.76, 1.0, 0.9), 1.8, false), at, {"basis": flat, "life": 0.45, "s0": 0.3, "s1": 1.8})
			var fwd := flat.y.rotated(n, _rng.randf_range(-0.6, 0.6))
			var side := fwd.cross(n).normalized()
			var hb := Basis(side, fwd, n)
			for h in 2:
				_fly(parent, q, _sprite_mat(14, Color(1.0, 0.84, 0.42, 1.0), 2.0, false), at + n * 0.01 + side * (0.13 if h == 0 else -0.13) + fwd * (0.1 if h == 0 else -0.12), {
					"basis": hb, "life": 1.0 - 0.15 * h, "s0": 0.3, "s1": 0.33})
			_fly(parent, _horn_mesh(), _horn_mat(), at + n * 0.15, {
				"vel": n * 2.8 + side * 0.8, "grav": 7.0, "life": 0.6, "s0": HORN_LEN, "s1": HORN_LEN * 0.9, "solid": true,
				"rot": Vector3(_rng.randf_range(6, 10), _rng.randf_range(12, 20), _rng.randf_range(-4, 4))})
			for i in int(14 * count):
				var d := (_rand_dir() * 0.8 + n).normalized()
				_fly(parent, q, _sprite_mat(6 if i % 2 == 0 else 1, MANE_COLOURS[i % 4] if i % 2 == 0 else Color(1.0, 0.92, 0.65), 2.0), at + n * 0.05, {
					"vel": d * _rng.randf_range(1.6, 3.2), "grav": 1.6, "drag": 2.2, "life": _rng.randf_range(0.8, 1.2),
					"s0": _rng.randf_range(0.13, 0.2), "s1": 0.03, "sway": 0.08, "spin": _rng.randf_range(-5.0, 5.0)})
		"lantern":
			# a warm flash, a ring of lantern light spreading over the surface, then a ring of little lights rising off it
			# and drifting outward like lanterns let go, moths of light fluttering up, sparks
			_fly(parent, q, _sprite_mat(0, Color(1.0, 0.92, 0.7, 1.0), 2.5), at + n * 0.35, {"life": 0.18, "s0": 1.1, "s1": 0.35})
			_fly(parent, q, _sprite_mat(3, Color(1.0, 0.72, 0.3, 0.95), 2.0, false), at, {"basis": flat, "life": 0.5, "s0": 0.3, "s1": 2.2})
			_fly(parent, q, _sprite_mat(0, Color(1.0, 0.6, 0.2, 0.6), 1.8, false), at, {"basis": flat, "life": 0.6, "s0": 1.0, "s1": 2.4})
			var lights := 10 if not on_demon else 7
			var a0 := _rng.randf() * TAU
			for i in lights:
				var a := a0 + TAU * i / lights
				var out := (flat.x * cos(a) + flat.y * sin(a))
				_fly(parent, q, _sprite_mat(0, Color(1.0, 0.8, 0.42, 1.0), 2.6), at + n * 0.12 + out * 0.15, {
					"vel": out * 2.4 + n * 0.5 + Vector3(0, 0.5, 0), "drag": 2.2, "life": _rng.randf_range(1.0, 1.25),
					"s0": 0.26, "s1": 0.16, "sway": 0.04})
				_fly(parent, q, _sprite_mat(1, Color(1.0, 0.95, 0.8, 1.0), 2.4), at + n * 0.12 + out * 0.15, {
					"vel": out * 2.4 + n * 0.5 + Vector3(0, 0.5, 0), "drag": 2.2, "life": 0.7,
					"s0": 0.14, "s1": 0.05, "sway": 0.04, "spin": 1.5})
			for i in int(5 * count):
				_fly(parent, q, _sprite_mat(15, Color(1.0, 0.86, 0.55, 1.0), 2.0), at + n * 0.15 + _rand_dir() * 0.2, {
					"vel": (_rand_dir() * 0.6 + n + Vector3(0, 0.6, 0)).normalized() * _rng.randf_range(0.8, 1.6), "drag": 1.4,
					"life": _rng.randf_range(1.0, 1.4), "s0": 0.16, "s1": 0.1, "sway": 0.14, "spin": _rng.randf_range(-0.5, 0.5)})
			for i in int(10 * count):
				_fly(parent, q, _sprite_mat(1, Color(1.0, 0.75, 0.35, 1.0), 2.3), at + n * 0.05, {
					"vel": (_rand_dir() + n).normalized() * _rng.randf_range(1.5, 3.0), "grav": 1.0, "drag": 2.4,
					"life": _rng.randf_range(0.4, 0.7), "s0": _rng.randf_range(0.1, 0.16), "s1": 0.02, "spin": _rng.randf_range(-5.0, 5.0)})
		"warden_orb":
			# a pulse: the orb swelling and gone in a flash, a ring of blue light with wisps winding in it sweeping out
			# over the surface and a second, deeper one after it, a pulse of the halo face-on, motes flung out low
			_fly(parent, q, _sprite_mat(0, Color(0.83, 0.91, 1.0, 1.0), 2.5), at + n * 0.35, {"life": 0.16, "s0": 1.0, "s1": 0.3})
			_fly(parent, _warden_orb_mesh(), _warden_orb_mat(), at + n * 0.2, {
				"life": 0.22, "s0": WARDEN_R, "s1": WARDEN_R * 2.2, "solid": true})
			_fly(parent, q, _sprite_mat(16, Color(0.3, 0.58, 1.0, 1.0), 2.2), at + n * 0.4, {"life": 0.4, "s0": 0.4, "s1": 2.0, "spin": 0.8})
			_fly(parent, q, _sprite_mat(16, Color(0.3, 0.58, 1.0, 1.0), 2.2, false), at, {"basis": flat, "life": 0.55, "s0": 0.3, "s1": 2.8, "spin": -0.6})
			_fly(parent, q, _sprite_mat(3, Color(0.12, 0.3, 0.95, 0.9), 2.0, false), at, {"basis": flat, "life": 0.8, "s0": 0.05, "s1": 1.9})
			for i in int(12 * count):
				var a := TAU * i / maxf(12.0 * count, 1.0) + _rng.randf_range(-0.2, 0.2)
				var out := flat.x * cos(a) + flat.y * sin(a)
				var pale := i % 3 == 0
				_fly(parent, q, _sprite_mat(1 if pale else 0, WARDEN_HOT if pale else Color(0.3, 0.55, 1.0, 1.0), 2.3), at + n * 0.08, {
					"vel": out * _rng.randf_range(2.5, 3.6) + n * 0.6, "drag": 2.6, "life": _rng.randf_range(0.5, 0.8),
					"s0": _rng.randf_range(0.12, 0.18), "s1": 0.02, "spin": _rng.randf_range(-5.0, 5.0)})
		"potion":
			# it shatters: a flash and a glint, shards of glass and the cork flung off and falling, a crown of drops, the
			# potion splashed out flat over whatever it hit (a ring racing out, a puddle that spreads a little and fades),
			# and a puff of its vapour curling up
			if _potion < 0:
				_potion_pick()
			var pc: Color = POTIONS[_potion]
			var pale := Color(pc.r * 0.45 + 0.55, pc.g * 0.45 + 0.55, pc.b * 0.45 + 0.55, 1.0)
			_fly(parent, q, _sprite_mat(0, pale, 2.4), at + n * 0.12, {"life": 0.14, "s0": 0.9, "s1": 0.25})
			_fly(parent, q, _sprite_mat(1, Color(1.0, 1.0, 1.0, 1.0), 2.4), at + n * 0.1, {"life": 0.2, "s0": 0.55, "s1": 0.05, "spin": 2.0})
			for i in int(9 * count) + 2:
				_fly(parent, _shard_mesh(i % 3), _potion_mat(_potion, 1), at + _rand_dir() * 0.04, {
					"vel": (_rand_dir() + n * 1.3).normalized() * _rng.randf_range(1.4, 3.0), "grav": 9.8,
					"life": _rng.randf_range(0.4, 0.6), "s0": _rng.randf_range(0.016, 0.03), "solid": true,
					"rot": _rand_dir() * 15.0, "basis": Basis.from_euler(_rand_dir() * 3.0)})
			_fly(parent, _potion_mesh(3), _potion_cork_mat(), at + n * 0.08, {
				"vel": n * 2.6 + _rand_dir() * 0.7, "grav": 9.8, "life": 0.55, "s0": 1.0, "solid": true, "rot": _rand_dir() * 16.0})
			for i in int(16 * count):
				var a := TAU * i / maxf(16.0 * count, 1.0) + _rng.randf_range(-0.2, 0.2)
				var out := flat.x * cos(a) + flat.y * sin(a)
				_fly(parent, q, _sprite_mat(4, Color(pc.r, pc.g, pc.b, 0.95), 1.5), at, {
					"vel": out * _rng.randf_range(1.0, 2.4) + n * _rng.randf_range(1.6, 3.4), "grav": 9.8,
					"life": _rng.randf_range(0.4, 0.62), "s0": _rng.randf_range(0.07, 0.12), "s1": 0.04})
			if not on_demon:
				_fly(parent, q, _sprite_mat(3, Color(pc.r, pc.g, pc.b, 0.8), 1.3, false), pos + n * 0.02, {
					"basis": flat, "life": 0.35, "s0": 0.15, "s1": 1.4})
				_fly(parent, q, _sprite_mat(17, Color(pc.r, pc.g, pc.b, 0.92), 1.0, false), pos + n * 0.012, {
					"basis": flat, "life": 3.2, "s0": 0.9, "s1": 1.15, "spin": 0.0001, "spin0": _rng.randf() * TAU})
			for i in 3:
				_fly(parent, q, _sprite_mat(18, Color(pale.r, pale.g, pale.b, 0.5), 1.15), at + n * 0.15 + _rand_dir() * 0.08, {
					"vel": n * 0.4 + Vector3(0, 0.55, 0) + _rand_dir() * 0.2, "drag": 1.2, "life": _rng.randf_range(1.0, 1.4),
					"s0": 0.3, "s1": 0.85, "spin": _rng.randf_range(-0.6, 0.6)})
			for i in int(6 * count):
				_fly(parent, q, _sprite_mat(1, pale, 2.2), at + n * 0.05, {
					"vel": (_rand_dir() + n).normalized() * _rng.randf_range(1.2, 2.6), "grav": 2.0, "drag": 2.2,
					"life": _rng.randf_range(0.3, 0.5), "s0": 0.13, "s1": 0.02, "spin": _rng.randf_range(-5.0, 5.0)})
		"acorn":
			# BONK: a cartoon burst and a ring on the surface, the cap popping off, the nut split in two halves flying
			# apart, crumbs, a puff of dust, a couple of notes knocked loose
			_fly(parent, q, _sprite_mat(0, Color(1.0, 0.93, 0.75, 1.0), 2.0), at + n * 0.1, {"life": 0.1, "s0": 0.5, "s1": 0.2})
			_fly(parent, q, _sprite_mat(19, Color(1.0, 0.92, 0.45, 1.0), 1.5), at + n * 0.2, {
				"life": 0.3, "s0": 0.35, "s1": 0.9, "spin": 0.0001, "spin0": _rng.randf() * TAU})
			_fly(parent, q, _sprite_mat(3, Color(1.0, 0.58, 0.18, 0.85), 1.4, false), at + n * 0.01, {"basis": flat, "life": 0.3, "s0": 0.1, "s1": 1.0})
			_fly(parent, _acorn_mesh(1), _acorn_mat(1), at + n * 0.07, {
				"vel": n * 3.0 + _rand_dir() * 0.8, "grav": 9.8, "life": 0.7, "s0": 1.0, "solid": true, "rot": _rand_dir() * 14.0})
			var side := flat.x.rotated(n, _rng.randf() * TAU)
			for s in [1.0, -1.0]:
				_fly(parent, _acorn_mesh(2), _acorn_mat(2), at + n * 0.05 + side * s * 0.015, {
					"vel": side * s * _rng.randf_range(1.2, 1.8) + n * _rng.randf_range(1.6, 2.3), "grav": 9.8, "life": 0.65,
					"s0": 1.0, "solid": true, "rot": _rand_dir() * 10.0,
					"basis": Basis.looking_at(-side * s, n)})   # (a half's round side is its +z: outward)
			for i in int(7 * count) + 2:
				_fly(parent, _shard_mesh(i % 3), _acorn_mat(3), at + n * 0.03 + _rand_dir() * 0.02, {
					"vel": (_rand_dir() + n * 1.2).normalized() * _rng.randf_range(0.9, 2.2), "grav": 9.8,
					"life": _rng.randf_range(0.35, 0.55), "s0": _rng.randf_range(0.006, 0.011), "solid": true,
					"rot": _rand_dir() * 15.0, "basis": Basis.from_euler(_rand_dir() * 3.0)})
			if not on_demon:
				for i in 4:
					var a := TAU * i / 4.0 + _rng.randf_range(-0.4, 0.4)
					var out := flat.x * cos(a) + flat.y * sin(a)
					_fly(parent, q, _sprite_mat(18, Color(0.74, 0.62, 0.45, 0.5), 1.0), at + n * 0.08, {
						"vel": out * _rng.randf_range(0.5, 0.9) + n * 0.25, "drag": 2.2, "life": _rng.randf_range(0.6, 0.9),
						"s0": 0.18, "s1": 0.6, "spin": _rng.randf_range(-0.6, 0.6)})
			for i in 2:
				_fly(parent, q, _sprite_mat(2, Color(1.0, 0.55, 0.14, 1.0), 1.5), at + n * 0.15 + _rand_dir() * 0.06, {
					"vel": n * 0.5 + Vector3(0, 0.6, 0) + _rand_dir() * 0.25, "drag": 1.4, "life": 0.7, "s0": 0.11, "s1": 0.06,
					"sway": 0.05})
		"herald_dagger":
			HeraldDagger.impact(self, parent, pos, n, on_demon, count)
		"rainbow_bubble":
			RainbowBubble.impact(self, parent, pos, n, on_demon, count)
		"rolling_pin":
			RollingPin.impact(self, parent, pos, n, on_demon, count)
		"harp_note":
			HarpNote.impact(self, parent, pos, n, on_demon, count)
		"moon_crescent":
			MoonCrescent.impact(self, parent, pos, n, on_demon, count)
		"coffee_cup":
			CoffeeCup.impact(self, parent, pos, n, on_demon, count)
		"chrome_wheel":
			ChromeWheel.impact(self, parent, pos, n, on_demon, count)
		"mirror_ball":
			MirrorBall.impact(self, parent, pos, n, on_demon, count)
		"snowball":
			Snowball.impact(self, parent, pos, n, on_demon, count)
		"circuit_block":
			CircuitBlock.impact(self, parent, pos, n, on_demon, count)
		"synth_wave":
			SynthWave.impact(self, parent, pos, n, on_demon, count)
		"arc_spark":
			ArcSpark.impact(self, parent, pos, n, on_demon, count)
		"singing_bolt":
			SingingBolt.impact(self, parent, pos, n, on_demon, count)
		"storm_bolt":
			# a bright forked flash: lightning cracking out across the surface, a ring of light, sparks
			_fly(parent, q, _sprite_mat(5, Color(0.75, 0.88, 1.0, 1.0), 2.6), at + n * 0.35, {"life": 0.22, "s0": 0.6, "s1": 2.2, "spin": _rng.randf() * TAU})
			_fly(parent, q, _sprite_mat(0, Color(0.92, 0.97, 1.0, 1.0), 2.8), at + n * 0.35, {"life": 0.14, "s0": 1.3, "s1": 0.3})
			_fly(parent, q, _sprite_mat(3, Color(0.55, 0.78, 1.0, 0.9), 2.0, false), at, {"basis": flat, "life": 0.28, "s0": 0.3, "s1": 1.7})
			var z := Zap.new()
			z.mat = _arc_mat()
			z.normal = n
			z.rng.seed = _rng.randi()
			z.count = 4 if on_demon else 6
			parent.add_child(z)
			z.global_position = at
			for i in int(10 * count):
				_fly(parent, q, _sprite_mat(1, Color(0.8, 0.92, 1.0, 1.0), 2.4), at + n * 0.05, {
					"vel": (_rand_dir() + n * 0.6).normalized() * _rng.randf_range(2.0, 4.5), "grav": 8.0, "drag": 1.0,
					"life": _rng.randf_range(0.25, 0.45), "s0": _rng.randf_range(0.12, 0.18), "s1": 0.01, "spin": _rng.randf_range(-8.0, 8.0)})
		_:
			if not on_demon:
				Effects.puff(parent, pos, Color(1.0, 0.95, 0.6, 0.7), 0.6)


static func _flat_basis(n: Vector3) -> Basis:
	# A quad (in its XY plane) lying on a surface with normal n.
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := n.cross(x).normalized()
	return Basis(x, y, n)


# ---------------------------------- shared resources ----------------------------------

static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func _shader(key: String, code: String) -> Shader:
	return _cached("shader_" + key, func():
		var s: Shader = load("res://scripts/shader_ahead.gd").of(code)
		return s)


static func _quad() -> Mesh:
	return _cached("quad", func():
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		return q)


# A glowing sprite: shape 0 soft dot, 1 four-point sparkle, 2 eighth note, 3 ring, 4 droplet,
# 5 burst of rays. Faces the camera unless face_cam is false (then it lies in its own XY plane).
static func _sprite_mat(shape: int, c: Color, boost: float, face_cam := true) -> ShaderMaterial:
	var key := "sprite_%d_%s_%.2f_%s" % [shape, c.to_html(), boost, face_cam]
	return _cached(key, func():
		var m := ShaderMaterial.new()
		m.shader = _shader("sprite", SPRITE_SHADER)
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("boost", boost)
		m.set_shader_parameter("shape", shape)
		m.set_shader_parameter("face_cam", face_cam)
		return m)


# --- Plain sprites (Dec 22, the six new angels' blessings): sprites with no per-instance uniform. Each is a unit quad
# whose own transform says everything about it: its X axis its size and turn, its Z axis (a flat quad has no use for one)
# how much of it there is (`fade`), its Y axis one spare number (`par`), both as a share of X's length.
static func _plain_basis(b: Basis, s: float, turn: float, fade := 1.0, par := 1.0) -> Basis:
	return b * Basis(Vector3.BACK, turn) * Basis.from_scale(Vector3(s, s * clampf(par, 0.01, 1.0), s * clampf(fade, 0.001, 1.0)))


# `key` names the blessing whose shapes these are: GLSL lines setting `a` and `c` (linear) for shape 1 and up; shape 0 is
# a soft dot. One shader a blessing, whatever it draws.
static func _plain_mat(key: String, shapes: String, shape: int, c: Color, boost := 1.1, face_cam := true) -> ShaderMaterial:
	return _cached("plain_%s_%d_%s_%.2f_%s" % [key, shape, c.to_html(), boost, face_cam], func():
		var m := ShaderMaterial.new()
		m.shader = _shader("plain_" + key, PLAIN_SPRITE.replace("$SHAPES", shapes))
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("boost", boost)
		m.set_shader_parameter("shape", shape)
		m.set_shader_parameter("face_cam", face_cam)
		return m)


# One that stays with the throw.
func _plain_sprite(mat: Material, s: float) -> MeshInstance3D:
	var mi := _mesh_child(self, _quad(), mat)
	mi.scale = Vector3.ONE * s
	return mi


# For a camera-facing sprite that stands off a surface (a splash off a wall): [how far to turn it so its up points along
# `n` as seen, that up in the world, how side on the surface is (1: seen along it, 0: looked at square)]. Looked at nearly
# square, it stands upright on the screen.
static func _stand(parent: Node, n: Vector3) -> Array:
	var cam := parent.get_viewport().get_camera_3d() if parent.is_inside_tree() else null
	if cam == null:
		return [0.0, Vector3.UP, 1.0]
	var v := Vector2(n.dot(cam.global_basis.x), n.dot(cam.global_basis.y))
	var side_on := v.length()
	if side_on < 0.35:
		v = Vector2(0.0, 1.0)
	v = v.normalized()
	return [v.angle() - PI * 0.5, cam.global_basis.x * v.x + cam.global_basis.y * v.y, side_on]


func _ribbon_mat() -> ShaderMaterial:
	var key := "ribbon_%s_%s" % [str(_look["style"]), color.to_html()]
	var tail: Color = _look["tail"]
	var style: int = _look["style"]
	var c := color
	return _cached(key, func():
		var m := ShaderMaterial.new()
		m.shader = _shader("ribbon", RIBBON_SHADER)
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("col2", tail)
		m.set_shader_parameter("style", style)
		return m)


static func _glow_mat(key: String, albedo: Color, glow: Color, energy: float) -> StandardMaterial3D:
	return _cached("glow_" + key, func():
		var m := StandardMaterial3D.new()
		m.albedo_color = albedo
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = energy
		m.roughness = 0.4
		return m)


static func _gold_mat(c: Color) -> StandardMaterial3D:
	return _cached("gold_" + c.to_html(), func():
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = 0.85
		m.roughness = 0.22
		m.metallic_specular = 0.8
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.1
		m.rim_enabled = true
		m.rim = 0.6
		return m)


static func _water_mat(c: Color) -> ShaderMaterial:
	return _cached("water_" + c.to_html(), func():
		var m := ShaderMaterial.new()
		m.shader = _shader("water", WATER_SHADER)
		m.set_shader_parameter("col", c)
		return m)


static func _orb_mat(c: Color) -> ShaderMaterial:
	return _cached("orb_" + c.to_html(), func():
		var m := ShaderMaterial.new()
		m.shader = _shader("orb", ORB_SHADER)
		m.set_shader_parameter("col", c)
		return m)


# The Stained-glass Saint's glass: mode 0 the rose window (its own colours), 1 a shard of `c`.
static func _glass_mat(c: Color, mode: int) -> ShaderMaterial:
	return _cached("glass_%d_%s" % [mode, c.to_html()], func():
		var m := ShaderMaterial.new()
		m.shader = _shader("glass", GLASS_SHADER)
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("mode", mode)
		return m)


static func _arc_mat() -> ShaderMaterial:
	return _cached("arc_mat", func():
		var m := ShaderMaterial.new()
		m.shader = _shader("arc", ARC_SHADER)
		m.set_shader_parameter("col", STORM_ARC)
		return m)


# The Prismatic Seraph's crystal (mode 0: the cut stone and its chips) and her orbits (mode 1).
static func _prism_mat(mode: int) -> ShaderMaterial:
	return _cached("prism_%d" % mode, func():
		var m := ShaderMaterial.new()
		m.shader = _shader("prism", PRISM_SHADER)
		m.set_shader_parameter("mode", mode)
		return m)


# A cut stone about 2 across: an octagonal table on a sloping crown, the girdle, a deep pavilion to a point below.
# Flat-shaded (each facet its own normal: the shader colours facets by it).
static func _gem_mesh() -> Mesh:
	return _cached("gem_mesh", func():
		var k := 8
		var girdle := []
		var table := []
		for i in k:
			var a := TAU * (i + 0.5) / k
			girdle.append(Vector3(cos(a), 0.0, sin(a)))
			table.append(Vector3(cos(a + PI / k) * 0.55, 0.42, sin(a + PI / k) * 0.55))
		var top := Vector3(0, 0.42, 0)
		var point := Vector3(0, -1.15, 0)
		var tris := []
		for i in k:
			var j := (i + 1) % k
			tris.append([top, table[i], table[j]])                      # the table
			tris.append([girdle[i], girdle[j], table[i]])               # the crown: kite facets in two triangles
			tris.append([girdle[j], table[j], table[i]])
			tris.append([girdle[i], point, girdle[j]])                  # the pavilion
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in tris:
			var a: Vector3 = t[0]
			var b: Vector3 = t[1]
			var d: Vector3 = t[2]
			var nrm := (b - a).cross(d - a).normalized()
			var mid := (a + b + d) / 3.0
			if nrm.dot(mid - Vector3(0, -0.2, 0)) < 0.0:
				nrm = -nrm
			else:          # Godot's front faces wind clockwise
				var s := b
				b = d
				d = s
			for v in [a, b, d]:
				st.set_normal(nrm)
				st.add_vertex(v)
		return st.commit())


# An orbit: a thin ring of radius ~1 lying in its XZ plane.
static func _orbit_mesh() -> Mesh:
	return _cached("orbit_mesh", func():
		var t := TorusMesh.new()
		t.inner_radius = 1.0
		t.outer_radius = 1.07
		t.rings = 40
		t.ring_segments = 5
		return t)


# The Pegasus Maiden's unicorn horn, 1 long down -Z (base at +0.5, tip at -0.5): a slim cone twisted with two ridges
# winding three and a half turns to the tip, the groove between them gilded (HORN_SHADER; UV: x round it, y base to tip).
static func _horn_mesh() -> Mesh:
	return _cached("horn_mesh", func():
		var na := 18
		var ns := 28
		var pos := func(a: float, s: float) -> Vector3:
			var ridge := 0.5 + 0.5 * cos(2.0 * a - s * TAU * 3.5)
			var r := 0.15 * pow(maxf(1.0 - s, 0.0), 0.85) * (0.9 + 0.17 * ridge) * (1.12 - 0.12 * smoothstep(0.0, 0.08, s))
			return Vector3(cos(a) * r, sin(a) * r, 0.5 - s)
		var nrm := func(a: float, s: float) -> Vector3:
			if s > 0.97:
				return Vector3.FORWARD
			var e := 0.01
			var da: Vector3 = pos.call(a + e, s) - pos.call(a - e, s)
			var ds: Vector3 = pos.call(a, s + e) - pos.call(a, maxf(s - e, 0.0))
			var nn := da.cross(ds).normalized()
			return nn if nn.dot(Vector3(cos(a), sin(a), 0.0)) > 0.0 else -nn
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var put := func(a: float, s: float, n: Vector3) -> void:
			st.set_normal(n)
			st.set_uv(Vector2(a / TAU, s))
			st.add_vertex(pos.call(a, s))
		for j in ns:
			var s0 := float(j) / ns
			var s1 := float(j + 1) / ns
			for i in na:
				var a0 := TAU * i / na
				var a1 := TAU * (i + 1) / na
				# (clockwise seen from outside: Godot's front faces)
				for v in [[a0, s0], [a1, s1], [a0, s1], [a0, s0], [a1, s0], [a1, s1]]:
					put.call(v[0], v[1], nrm.call(v[0], v[1]))
		for i in na:   # the base, closed
			var a0 := TAU * i / na
			var a1 := TAU * (i + 1) / na
			for v in [[a1, 0.0], [a0, 0.0]]:
				put.call(v[0], v[1], Vector3.BACK)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(0.0, 0.0))
			st.add_vertex(Vector3(0, 0, 0.5))
		return st.commit())


static func _horn_mat() -> ShaderMaterial:
	return _cached("horn_mat", func():
		var m := ShaderMaterial.new()
		m.shader = _shader("horn", HORN_SHADER)
		return m)


# The Lantern Guide's lantern, about 0.3 tall round its middle: the brass (a pierced dome cap, a base with a foot) or
# the glass (a six-sided prism, the candle's light in it: LANTERN_GLASS_SHADER). Flat-shaded, six sides.
static func _lantern_mesh(glass: bool) -> Mesh:
	return _cached("lantern_mesh_%s" % glass, func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if glass:
			_lathe(st, [[0.0, -0.07], [0.07, -0.07], [0.07, 0.07], [0.0, 0.07]], 6, 0.0)
		else:
			_lathe(st, [[0.0, 0.068], [0.076, 0.068], [0.086, 0.072], [0.088, 0.081], [0.072, 0.089], [0.047, 0.11],
					[0.024, 0.127], [0.021, 0.14], [0.013, 0.149], [0.0, 0.152]], 6, 0.11)
			_lathe(st, [[0.0, -0.068], [0.08, -0.068], [0.088, -0.076], [0.085, -0.089], [0.062, -0.097], [0.0, -0.1]], 6, -0.084)
			for i in 6:   # its six posts, at the glass's corners
				var a := TAU * i / 6.0
				var c := Vector3(cos(a), 0.0, sin(a)) * 0.072
				_lathe(st, [[0.0, -0.07], [0.0075, -0.07], [0.0075, 0.07], [0.0, 0.07]], 4, 0.0, c)
		return st.commit())


# A solid of revolution about Y into st: profile [[radius, y], ...], n sides (corners from angle 0), flat-shaded, each
# face turned out from the axis point at height yc (both from `at`).
static func _lathe(st: SurfaceTool, profile: Array, n: int, yc: float, at := Vector3.ZERO) -> void:
	var centre := at + Vector3(0, yc, 0)
	for k in profile.size() - 1:
		for i in n:
			var pts := []
			for c in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var a: float = TAU * c[1] / n
				var pr: Array = profile[c[0]]
				pts.append(at + Vector3(cos(a) * pr[0], pr[1], sin(a) * pr[0]))
			for t in [[pts[0], pts[1], pts[2]], [pts[0], pts[2], pts[3]]]:
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var d: Vector3 = t[2]
				var nrm := (b - a).cross(d - a)
				if nrm.length() < 1e-9:
					continue
				nrm = nrm.normalized()
				if nrm.dot((a + b + d) / 3.0 - centre) < 0.0:
					nrm = -nrm
				else:          # Godot's front faces wind clockwise
					var s := b
					b = d
					d = s
				for v in [a, b, d]:
					st.set_normal(nrm)
					st.add_vertex(v)


static func _lantern_brass_mat() -> StandardMaterial3D:
	return _cached("lantern_brass", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#c9a04e")
		m.metallic = 0.75
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = Color("#7a5520")
		m.emission_energy_multiplier = 0.5
		m.rim_enabled = true
		m.rim = 0.4
		return m)


static func _lantern_glass_mat() -> ShaderMaterial:
	return _cached("lantern_glass", func():
		var m := ShaderMaterial.new()
		m.shader = _shader("lantern_glass", LANTERN_GLASS_SHADER)
		return m)


static func _warden_orb_mesh() -> Mesh:
	return _cached("warden_orb_mesh", func():
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 24
		s.rings = 12
		return s)


static func _warden_orb_mat() -> ShaderMaterial:
	return _cached("warden_orb_mat", func():
		var m := ShaderMaterial.new()
		m.shader = _shader("warden_orb", WARDEN_ORB_SHADER)
		return m)


# The Alchemist's bottles, about 0.19 tall round their middle, all with the same neck and lip (so one cork fits):
# 0 a round flask, 1 a cone flask, 2 a tall shouldered bottle; 3 the cork (round its own middle). Smooth, 16 sides.
const POTION_NECK := [[0.0185, 0.072], [0.0235, 0.0755], [0.0235, 0.083], [0.017, 0.0855], [0.0, 0.0855]]


static func _potion_mesh(which: int) -> Mesh:
	return _cached("potion_mesh_%d" % which, func():
		var prof := []
		match which:
			0:
				prof = [[0.0, -0.0848]]
				for k in 13:
					var a := deg_to_rad(lerpf(-62.0, 70.0, k / 12.0))
					prof.append([0.062 * cos(a), -0.03 + 0.062 * sin(a)])
				prof += [[0.019, 0.036]]
			1:
				prof = [[0.0, -0.085], [0.046, -0.085], [0.052, -0.082], [0.0545, -0.075], [0.036, -0.022], [0.021, 0.025],
						[0.019, 0.036]]
			2:
				prof = [[0.0, -0.088], [0.03, -0.088], [0.034, -0.085], [0.0355, -0.076], [0.0355, -0.002], [0.033, 0.016],
						[0.025, 0.03], [0.019, 0.04]]
			_:
				prof = [[0.0, -0.016], [0.0155, -0.016], [0.0165, 0.008], [0.019, 0.011], [0.0185, 0.0145], [0.0, 0.0155]]
		if which < 3:
			prof += POTION_NECK
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lathe_smooth(st, prof, 16)
		return st.commit())


# A smooth solid of revolution about Y: profile [[radius, y], ...] from the bottom up, n sides, normals across the
# profile's own slope (so it shades round), faces turned outward.
static func _lathe_smooth(st: SurfaceTool, prof: Array, n: int, arc := TAU) -> void:   # (arc < TAU: part way round, the acorn's halves)
	var nr := []
	for k in prof.size():
		var a: Array = prof[maxi(k - 1, 0)]
		var b: Array = prof[mini(k + 1, prof.size() - 1)]
		var d := Vector2(b[0] - a[0], b[1] - a[1]).normalized()
		nr.append(Vector2(d.y, -d.x))   # (outward: the profile runs bottom to top)
	for k in prof.size() - 1:
		for i in n:
			var q := []
			for c in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var ang: float = arc * c[1] / n
				var pr: Array = prof[c[0]]
				var nn: Vector2 = nr[c[0]]
				q.append([Vector3(cos(ang) * pr[0], pr[1], sin(ang) * pr[0]), Vector3(cos(ang) * nn.x, nn.y, sin(ang) * nn.x).normalized()])
			for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var face: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
				if face.length() < 1e-10:
					continue
				var out: Vector3 = t[0][1] + t[1][1] + t[2][1]
				var tri: Array = [t[0], t[2], t[1]] if face.dot(out) > 0.0 else t   # (Godot's front faces wind clockwise)
				for v in tri:
					st.set_normal(v[1])
					st.add_vertex(v[0])


# mode 0 a bottle and its potion, 1 a shard of its glass (two-sided).
static func _potion_mat(i: int, mode: int) -> ShaderMaterial:
	return _cached("potion_%d_%d" % [i, mode], func():
		var m := ShaderMaterial.new()
		m.shader = _shader("potion" if mode == 0 else "potion_shard",
				POTION_SHADER if mode == 0 else POTION_SHADER.replace("cull_back", "cull_disabled"))
		m.set_shader_parameter("liq", POTIONS[i])
		m.set_shader_parameter("mode", mode)
		return m)


static func _potion_cork_mat() -> StandardMaterial3D:
	return _cached("potion_cork", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#b08355")
		m.roughness = 0.85
		return m)


# The acorn, ACORN_K times these sizes (m): 0 the nut (a blunt point at the bottom, a flat scar on top), 1 its cap (a
# scaly cup with a stalk, its underside closed), 2 one half of the split nut (the nut's +z half, open: drawn two-sided).
const ACORN_K := 1.25
const ACORN_NUT := [[0.0, -0.067], [0.0035, -0.0655], [0.009, -0.061], [0.018, -0.052], [0.028, -0.039], [0.036, -0.024],
		[0.0415, -0.009], [0.044, 0.004], [0.0435, 0.014], [0.041, 0.02], [0.0, 0.022]]


static func _acorn_mesh(which: int) -> Mesh:
	return _cached("acorn_mesh_%d" % which, func():
		var prof: Array = ACORN_NUT
		if which == 1:
			prof = [[0.0, 0.019], [0.03, 0.013], [0.044, 0.0075], [0.0485, 0.0065], [0.0515, 0.011], [0.051, 0.02],
					[0.046, 0.029], [0.036, 0.037], [0.021, 0.042], [0.0075, 0.0445], [0.0055, 0.047], [0.005, 0.058],
					[0.0, 0.0595]]
		var sc := []
		for pr in prof:
			sc.append([pr[0] * ACORN_K, pr[1] * ACORN_K])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if which == 2:
			_lathe_smooth(st, sc, 9, PI)
		else:
			_lathe_smooth(st, sc, 18)
		return st.commit())


# mode 0 the nut, 1 the cap, 2 a half (its inside pale), 3 a crumb of the kernel.
static func _acorn_mat(mode: int) -> ShaderMaterial:
	return _cached("acorn_%d" % mode, func():
		var m := ShaderMaterial.new()
		m.shader = _shader("acorn", ACORN_SHADER)
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("k", ACORN_K)
		return m)


static func _feather_mat() -> StandardMaterial3D:
	return _cached("feather_mat", func():
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color.WHITE
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.85
		m.emission_enabled = true
		m.emission = Color(0.75, 0.8, 0.95)
		m.emission_energy_multiplier = 0.18
		m.rim_enabled = true
		m.rim = 0.25
		return m)


static func _page_mat() -> StandardMaterial3D:
	return _cached("page_mat", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.96, 0.82)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.emission_enabled = true
		m.emission = Color(1.0, 0.85, 0.45)
		m.emission_energy_multiplier = 0.9
		return m)


static func _halo_mesh() -> Mesh:
	return _cached("halo_mesh", func():
		var t := TorusMesh.new()
		t.inner_radius = 0.14
		t.outer_radius = 0.2
		t.rings = 20
		t.ring_segments = 6
		return t)


# The rose window: a disc of radius 1 in its XY plane (UV = the point on it, -1..1), a little thick, its rim a
# band of lead (UV2.x 1).
static func _rose_mesh() -> Mesh:
	return _cached("rose_mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 32
		var th := 0.07
		for side in [1.0, -1.0]:
			for i in n:
				var a0 := TAU * i / n
				var a1 := TAU * (i + 1) / n
				var pts := [Vector2.ZERO, Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1))]
				if side < 0.0:
					pts = [pts[0], pts[2], pts[1]]
				for q in pts:
					st.set_normal(Vector3(0, 0, side))
					st.set_uv(q)
					st.set_uv2(Vector2.ZERO)
					st.add_vertex(Vector3(q.x, q.y, side * th))
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var e0 := Vector3(cos(a0), sin(a0), 0.0)
			var e1 := Vector3(cos(a1), sin(a1), 0.0)
			for v in [[e0, th], [e1, th], [e1, -th], [e0, th], [e1, -th], [e0, -th]]:
				var e: Vector3 = v[0]
				st.set_normal(e)
				st.set_uv(Vector2(e.x, e.y))
				st.set_uv2(Vector2(1.0, 0.0))
				st.add_vertex(e + Vector3(0, 0, v[1]))
		return st.commit())


# A shard of glass about 2 across in its XY plane (three shapes): a fan from its middle, UV.x 1 there and 0 at its
# edge (where the lead is).
static func _shard_mesh(which: int) -> Mesh:
	return _cached("shard_mesh_%d" % which, func():
		var r := RandomNumberGenerator.new()
		r.seed = 4111 + which * 97
		var k := 5 + which % 2
		var rim := []
		for i in k:
			var a := TAU * (i + r.randf_range(-0.25, 0.25)) / k
			rim.append(Vector3(cos(a), sin(a), 0.0) * r.randf_range(0.55, 1.0) * Vector3(1.0, 1.3, 1.0))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in k:
			for v in [[Vector3.ZERO, 1.0], [rim[i], 0.0], [rim[(i + 1) % k], 0.0]]:
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(v[1], 0.0))
				st.add_vertex(v[0])
		return st.commit())


static func _page_mesh() -> Mesh:
	return _cached("page_mesh", func():
		var q := QuadMesh.new()
		q.size = Vector2(0.13, 0.17)
		return q)


# A 3D star: six long spikes along the axes and eight short ones on the diagonals.
static func _star_mesh() -> Mesh:
	return _cached("star_mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var dirs := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				for sz in [-1, 1]:
					dirs.append(Vector3(sx, sy, sz).normalized() * 0.55)
		for d in dirs:
			var dn: Vector3 = (d as Vector3).normalized()
			var u := dn.cross(Vector3.UP if absf(dn.y) < 0.9 else Vector3.RIGHT).normalized()
			var w := dn.cross(u)
			var r := 0.045
			var tip: Vector3 = d * 0.26
			var base := [u * r, w * r, -u * r, -w * r]
			for i in 4:
				st.add_vertex(base[i])
				st.add_vertex(base[(i + 1) % 4])
				st.add_vertex(tip)
		st.generate_normals()
		return st.commit())


# A feather 0.5 m long along Z (tip at -Z): bare quill, then two curved vanes, one narrower.
static func _feather_mesh() -> Mesh:
	return _cached("feather_mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 9
		var z0 := 0.16
		var z1 := -0.26
		for side in [1.0, -0.72]:
			for i in steps:
				var a := float(i) / steps
				var b := float(i + 1) / steps
				var za := lerpf(z0, z1, a)
				var zb := lerpf(z0, z1, b)
				var wa: float = 0.075 * pow(sin(PI * pow(a, 0.75)), 0.6) * side
				var wb: float = 0.075 * pow(sin(PI * pow(b, 0.75)), 0.6) * side
				var notch := 0.55 if i == 5 and side > 0.0 else 1.0   # a little split in the vane
				var ea := Vector3(wa * notch, -absf(wa) * 0.5, za + 0.035)
				var eb := Vector3(wb, -absf(wb) * 0.5, zb + 0.035)
				var ca := Vector3(0, 0, za)
				var cb := Vector3(0, 0, zb)
				var edge := Color(0.72, 0.78, 0.92)
				var mid := Color(1, 1, 1)
				st.set_color(mid); st.add_vertex(ca)
				st.set_color(edge.lerp(Color(0.7, 0.78, 0.95), a)); st.add_vertex(ea)
				st.set_color(edge.lerp(Color(0.7, 0.78, 0.95), b)); st.add_vertex(eb)
				st.set_color(mid); st.add_vertex(ca)
				st.set_color(edge.lerp(Color(0.7, 0.78, 0.95), b)); st.add_vertex(eb)
				st.set_color(mid); st.add_vertex(cb)
		# The quill: a thin raised strip down the middle.
		var qc := Color(0.95, 0.88, 0.7)
		var qa := Vector3(0.006, 0.004, 0.25)
		var qb := Vector3(-0.006, 0.004, 0.25)
		var qd := Vector3(0.003, 0.004, z1)
		var qe := Vector3(-0.003, 0.004, z1)
		st.set_color(qc)
		for v in [qa, qb, qd, qb, qe, qd]:
			st.add_vertex(v)
		st.generate_normals()
		return st.commit())


# An eighth note in its XY plane: tilted oval head, stem, curved flag.
static func _note_mesh() -> Mesh:
	return _cached("note_mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var head := SphereMesh.new()
		head.radius = 1.0
		head.height = 2.0
		head.radial_segments = 10
		head.rings = 5
		st.append_from(head, 0, Transform3D(Basis(Vector3.BACK, 0.45).scaled(Vector3(0.085, 0.06, 0.05)), Vector3(-0.04, -0.12, 0)))
		var stem := BoxMesh.new()
		stem.size = Vector3(0.022, 0.28, 0.03)
		st.append_from(stem, 0, Transform3D(Basis(), Vector3(0.03, 0.02, 0)))
		var flag := BoxMesh.new()
		flag.size = Vector3(0.09, 0.03, 0.03)
		st.append_from(flag, 0, Transform3D(Basis(Vector3.BACK, -0.75), Vector3(0.065, 0.12, 0)))
		st.append_from(flag, 0, Transform3D(Basis(Vector3.BACK, -0.35), Vector3(0.095, 0.075, 0)))
		return st.commit())


# The Holy Scripture: red cover, glowing pages, gold spine band, corners and a cross on each side.
static func _book_mesh() -> Mesh:
	return _cached("book_mesh", func():
		var cover_m := StandardMaterial3D.new()
		cover_m.albedo_color = Color(0.5, 0.11, 0.1)
		cover_m.roughness = 0.55
		cover_m.rim_enabled = true
		cover_m.rim = 0.3
		var page_m := StandardMaterial3D.new()
		page_m.albedo_color = Color(1.0, 0.95, 0.75)
		page_m.emission_enabled = true
		page_m.emission = Color(1.0, 0.85, 0.4)   # holy glow from the pages
		page_m.emission_energy_multiplier = 2.0
		var gold_m := StandardMaterial3D.new()
		gold_m.albedo_color = Color(1.0, 0.78, 0.3)
		gold_m.metallic = 0.9
		gold_m.roughness = 0.25
		gold_m.emission_enabled = true
		gold_m.emission = Color(1.0, 0.7, 0.25)
		gold_m.emission_energy_multiplier = 0.6
		var parts := {
			cover_m: [[Vector3(0.32, 0.09, 0.42), Vector3.ZERO]],
			page_m: [[Vector3(0.3, 0.07, 0.4), Vector3(0.015, 0, 0)]],
			gold_m: [
				[Vector3(0.03, 0.098, 0.43), Vector3(-0.152, 0, 0)],           # spine band
				[Vector3(0.035, 0.01, 0.22), Vector3(0.0, 0.048, 0.0)],        # cross, top
				[Vector3(0.14, 0.01, 0.035), Vector3(0.0, 0.048, -0.045)],
				[Vector3(0.035, 0.01, 0.22), Vector3(0.0, -0.048, 0.0)],       # cross, bottom
				[Vector3(0.14, 0.01, 0.035), Vector3(0.0, -0.048, -0.045)],
				[Vector3(0.05, 0.096, 0.05), Vector3(0.14, 0, 0.19)],          # corners
				[Vector3(0.05, 0.096, 0.05), Vector3(0.14, 0, -0.19)],
			],
		}
		var mesh := ArrayMesh.new()
		for mat in parts:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for part in parts[mat]:
				var b := BoxMesh.new()
				b.size = part[0]
				st.append_from(b, 0, Transform3D(Basis(), part[1]))
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		return mesh)


const SPRITE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float boost = 1.5;
uniform int shape = 0;
uniform bool face_cam = true;
instance uniform float fade = 1.0;
instance uniform float spin = 0.0;
instance uniform float lie_flat = 0.0;

void vertex() {
	if (face_cam && lie_flat < 0.5) {
		mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
				vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
				vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	} else if (lie_flat > 0.5) {
		// lying in the parent's XZ plane (a quad is XY): turn it flat
		VERTEX = vec3(VERTEX.x, 0.0, VERTEX.y);
	}
}

// value noise on a whole-number hash (a sin hash breaks along the lattice's edges)
float hh(vec2 c) {
	uvec2 u = uvec2(ivec2(c) + ivec2(65536));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) / 4294967295.0;
}
float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
// the Prismatic pair's rainbow (prismatic_fiend_head.gd rainbow_code()), as seen: 0 red .. 1 violet
vec3 spec(float t) {
	float h = clamp(t, 0.0, 1.0) * 0.8;
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float cs = cos(spin);
	float sn = sin(spin);
	p = vec2(cs * p.x - sn * p.y, sn * p.x + cs * p.y);
	float r = length(p);
	float a = 0.0;
	float k16 = 0.0;   // (shape 16's wisps, for its colour)
	if (shape == 0) {
		a = pow(max(0.0, 1.0 - r), 2.2);
	} else if (shape == 1) {
		float rays = max(0.0, 1.0 - abs(p.x) * 9.0 - abs(p.y)) + max(0.0, 1.0 - abs(p.y) * 9.0 - abs(p.x));
		a = clamp(rays * 1.2 + pow(max(0.0, 1.0 - r * 2.6), 2.0), 0.0, 1.0);
	} else if (shape == 2) {
		vec2 h = p - vec2(-0.2, -0.5);
		h = vec2(0.9 * h.x + 0.44 * h.y, -0.44 * h.x + 0.9 * h.y);
		float head = length(h * vec2(1.0, 1.5)) - 0.28;
		float stem = max(abs(p.x - 0.05) - 0.055, abs(p.y - 0.12) - 0.62);
		float fx = p.x - 0.05;
		float flag = max(abs(p.y - (0.68 - fx * 0.9 - fx * fx * 0.8)) - 0.1, max(-fx, fx - 0.42));
		float d = min(head, min(stem, flag));
		a = 1.0 - smoothstep(-0.02, 0.04, d);
		a = max(a, 0.35 * (1.0 - smoothstep(0.0, 0.3, d)));
	} else if (shape == 3) {
		a = pow(max(0.0, 1.0 - abs(r - 0.78) * 7.0), 1.5) + 0.15 * pow(max(0.0, 1.0 - r), 2.0);
	} else if (shape == 4) {
		vec2 q = vec2(p.x, p.y + 0.25);
		float body = length(q) - 0.55;
		float tip = max(abs(p.x) - (0.8 - p.y) * 0.45, -q.y);
		float d = min(body, max(tip, p.y - 0.85));
		a = 1.0 - smoothstep(-0.05, 0.05, d);
		a *= 0.75 + 0.25 * smoothstep(0.35, 0.0, length(p - vec2(-0.2, -0.05)));
	} else if (shape == 6) {
		// a soft little five-pointed star (Pixie Dust)
		float ang = atan(p.y, p.x) - 1.5708;
		float k = 0.5 + 0.5 * cos(ang * 5.0);
		float d = r - mix(0.38, 0.92, pow(k, 2.5));
		a = 1.0 - smoothstep(-0.06, 0.04, d);
		a = max(a, 0.4 * pow(max(0.0, 1.0 - r), 2.0));
	} else if (shape == 7) {
		// a soft flash of rainbow-tinted light (Stained-glass Saint): a pale heart, prism colours round it
		a = pow(max(0.0, 1.0 - r), 1.5) + 0.35 * pow(max(0.0, 1.0 - abs(r - 0.62) * 4.0), 2.0);
	} else if (shape == 8) {
		// a crackling ball of lightning (Storm Seraph): a white-hot heart in a blue glow, jagged filaments flickering
		// out of it, new ones many times a second
		float ang = atan(p.y, p.x);
		float fl = floor(TIME * 22.0);
		a = pow(max(0.0, 1.0 - r * 1.7), 2.0) * 1.4 + pow(max(0.0, 1.0 - r), 3.0) * 0.45;
		for (int i = 0; i < 4; i++) {
			float s1 = fract(sin((fl + float(i) * 7.13) * 12.9898) * 43758.5453);
			float s2 = fract(s1 * 91.7);
			float kink = floor(r * 7.0);
			float th = s1 * 6.2832 + (fract(sin((kink + s2 * 13.0) * 78.233) * 43758.5453) - 0.5) * 0.7 * min(r * 3.0, 1.0);
			float dd = abs(sin((ang - th) * 0.5)) * 2.0 * r;
			a += exp(-dd * 34.0) * (1.0 - smoothstep(0.35 + 0.45 * s2, 0.5 + 0.45 * s2, r)) * 0.95;
		}
	} else if (shape == 9) {
		// a ball of holy fire (Rising Phoenix): a white-gold heart, ragged tongues of flame licking up off it
		vec2 q = vec2(p.x, p.y < 0.0 ? p.y : p.y * 0.6);
		float n = vnoise(vec2(p.x * 3.2, p.y * 2.6 - TIME * 5.5)) * 0.65 + vnoise(vec2(p.x * 7.0, p.y * 6.0 - TIME * 9.0)) * 0.35;
		float rr = length(q) + (n - 0.5) * 0.5 * smoothstep(0.12, 0.45, length(q)) - max(p.y, 0.0) * 0.12;
		a = (1.0 - smoothstep(0.38, 0.56, rr)) + pow(max(0.0, 1.0 - r), 2.0) * 0.3;
		r = rr;   // (the colour runs by the flame's own shape)
	} else if (shape == 10) {
		// a pair of flame wings spread from the middle (Rising Phoenix): each an arm curving up and out to the wrist and
		// on to the tip, six feathers of fire hanging down and out from it, longest at the tip, their ends flickering
		vec2 q = vec2(abs(p.x), p.y + 0.06);   // (every feather ends inside the quad: past it they were cut square)
		float arm = 9.0;
		vec2 prev = vec2(0.04, -0.05);
		for (int i = 1; i <= 8; i++) {
			float s = float(i) / 8.0;
			vec2 pt = mix(mix(vec2(0.04, -0.05), vec2(0.3, 0.6), s), mix(vec2(0.3, 0.6), vec2(0.62, 0.5), s), s);
			vec2 e = pt - prev;
			float h = clamp(dot(q - prev, e) / dot(e, e), 0.0, 1.0);
			arm = min(arm, length(q - prev - e * h) - mix(0.075, 0.035, s));
			prev = pt;
		}
		float w0 = 1.0 - smoothstep(-0.01, 0.015, arm);
		for (int i = 0; i < 6; i++) {
			float s = mix(0.22, 1.0, float(i) / 5.0);
			vec2 root = mix(mix(vec2(0.04, -0.05), vec2(0.3, 0.6), s), mix(vec2(0.3, 0.6), vec2(0.62, 0.5), s), s);
			float th = mix(-1.5, -0.95, s);
			vec2 dir = vec2(cos(th), sin(th));
			vec2 d = q - root;
			float along = dot(d, dir);
			float side = abs(d.x * dir.y - d.y * dir.x);
			float len = mix(0.4, 0.6, s) * (0.92 + 0.08 * sin(TIME * 10.0 + s * 9.0));
			float hw = 0.085 * (1.0 - smoothstep(0.45 * len, len, along)) + 0.004;
			float f = (1.0 - smoothstep(hw * 0.65, hw, side)) * step(-0.02, along) * step(along, len);
			w0 = max(w0, f);
		}
		float fl = vnoise(vec2(q.x * 6.0, q.y * 6.0 + TIME * 4.0));
		a = w0 * (0.72 + 0.28 * fl);
		a = max(a, pow(max(0.0, 1.0 - r * 3.0), 2.0));
	} else if (shape == 11) {
		// the Prismatic Seraph's star: four long thin rays and four short ones between, a white heart, a rainbow corona
		float rays = max(0.0, 1.0 - abs(p.x) * 14.0 - abs(p.y) * 1.05) + max(0.0, 1.0 - abs(p.y) * 14.0 - abs(p.x) * 1.05);
		vec2 d = vec2(p.x + p.y, p.x - p.y) * 0.7071;
		rays += 0.5 * (max(0.0, 1.0 - abs(d.x) * 16.0 - abs(d.y) * 1.9) + max(0.0, 1.0 - abs(d.y) * 16.0 - abs(d.x) * 1.9));
		float corona = exp(-pow(abs((r - 0.5) * 9.0), 2.0)) * 0.32;
		a = clamp(rays + pow(max(0.0, 1.0 - r * 3.2), 2.0) + corona, 0.0, 1.0);
	} else if (shape == 12) {
		// a ring of the rainbow (red outside, violet inside), a faint glow within
		a = smoothstep(0.6, 0.68, r) * (1.0 - smoothstep(0.9, 0.97, r)) * 0.9 + 0.1 * pow(max(0.0, 1.0 - r), 2.0);
	} else if (shape == 13) {
		// a little rainbow: a bow over the middle of the bottom edge, its feet fading out
		vec2 q = p - vec2(0.0, -0.6);
		float rr = length(q);
		a = smoothstep(0.52, 0.6, rr) * (1.0 - smoothstep(0.9, 0.97, rr)) * smoothstep(-0.05, 0.4, q.y) * 0.9;
		r = rr;   // (the colour runs across the bow)
	} else if (shape == 14) {
		// a hoof print (Pegasus Maiden): a glowing gold horseshoe, its toe up, open at the heel, three nail holes a side
		vec2 q = vec2(p.x, p.y * 1.08 - 0.04);
		float rq = length(q);
		float ang = atan(q.x, -q.y);   // 0 straight down: the heel's opening
		float open = 1.0 - smoothstep(0.5, 0.68, abs(ang));
		float d = abs(rq - 0.56) - 0.15;
		float shoe = (1.0 - smoothstep(-0.02, 0.03, d)) * (1.0 - open);
		float holes = 0.0;
		for (int i = 0; i < 3; i++) {
			float h = 1.25 + float(i) * 0.6;
			holes += 1.0 - smoothstep(0.035, 0.06, length(vec2(abs(q.x), q.y) - 0.56 * vec2(sin(h), -cos(h))));
		}
		a = shoe * (1.0 - 0.75 * clamp(holes, 0.0, 1.0)) + 0.3 * pow(max(0.0, 1.0 - abs(d) * 3.0), 2.0) * (1.0 - open);
		a *= 1.0 - smoothstep(0.85, 1.0, r);
	} else if (shape == 15) {
		// a moth of light (Lantern Guide): a bright little body, two pairs of soft wings beating (out of step: `spin`)
		float flap = 0.3 + 0.7 * abs(sin(TIME * 22.0 + spin * 7.0));
		vec2 q = vec2(abs(p.x) / flap, p.y);
		float up = length((q - vec2(0.4, 0.16)) * vec2(1.0, 1.3)) - 0.34;
		float lo = length((q - vec2(0.3, -0.3)) * vec2(1.2, 1.4)) - 0.22;
		float body = length(p * vec2(5.0, 1.5)) - 0.45;
		a = (1.0 - smoothstep(-0.05, 0.05, min(up, lo))) * 0.7 + 0.3 * pow(max(0.0, 1.0 - r), 2.0);
		a = max(a, 1.0 - smoothstep(-0.03, 0.04, body));
		a *= 1.0 - smoothstep(0.85, 1.0, r);
	} else if (shape == 16) {
		// the Veiled Warden's halo (and his pulse): a soft ring of blue light, wisps winding round in it
		float ang = atan(p.y, p.x);
		k16 = 0.5 + 0.5 * sin(ang * 3.0 + r * 9.0 - TIME * 3.0) * sin(-ang * 2.0 + r * 5.0 + TIME * 1.7 + 2.0);
		float ring = exp(-pow(abs((r - 0.52) * 5.5), 2.0));
		a = ring * (0.5 + 0.65 * smoothstep(0.35, 0.95, k16)) + 0.22 * pow(max(0.0, 1.0 - r), 2.0);
		a *= 1.0 - smoothstep(0.82, 1.0, r);
		k16 *= ring;
	} else if (shape == 17) {
		// a splash of potion lying on whatever it hit (Alchemist): a ragged pool, runs reaching out of it, drops flung
		// round it; `spin` (fixed for each splash) is its shape. Darker inside, a bright wet rim and a sheen.
		float ang = atan(p.y, p.x);
		vec2 dirn = vec2(cos(ang), sin(ang));
		float rad = 0.46 + 0.1 * (vnoise(dirn * 2.2 + vec2(spin * 3.1, spin * 1.7)) - 0.5) * 2.0
				+ 0.05 * sin(ang * 7.0 + spin * 5.0);
		float runs = 0.0;
		for (int i = 0; i < 5; i++) {
			float th = float(i) * 1.2566 + sin(spin * (1.3 + float(i))) * 0.5;
			float dd = abs(sin((ang - th) * 0.5)) * 2.0;
			runs = max(runs, (0.1 + 0.05 * sin(spin * 2.0 + float(i))) * exp(-dd * dd * 90.0));
		}
		float d = r - rad - runs;
		float drops = 0.0;
		for (int i = 0; i < 5; i++) {
			float th = float(i) * 1.2566 + sin(spin * (2.1 + float(i) * 0.7)) * 0.6;
			float rr = 0.74 + 0.12 * sin(spin * 3.0 + float(i) * 2.3);
			float s = 0.03 + 0.025 * (0.5 + 0.5 * sin(spin * 4.0 + float(i)));
			drops = max(drops, 1.0 - smoothstep(s - 0.012, s + 0.008, length(p - rr * vec2(cos(th), sin(th)))));
		}
		a = max(1.0 - smoothstep(-0.02, 0.012, d), drops) * 0.92;
		k16 = smoothstep(-0.12, -0.01, d) + drops * 0.6;   // (the rim, for its colour)
		a *= 1.0 - smoothstep(0.9, 1.0, r);
	} else if (shape == 18) {
		// a puff of potion vapour (Alchemist): a soft lumpy cloud
		float n = vnoise(p * 3.0 + vec2(7.3, 2.1)) * 0.65 + vnoise(p * 6.5 + vec2(1.7, 9.4)) * 0.35;
		a = (1.0 - smoothstep(0.25, 0.85, r + (n - 0.5) * 0.55)) * (0.55 + 0.45 * n);
		a *= 1.0 - smoothstep(0.85, 1.0, r);
	} else if (shape == 19) {
		// a cartoon "bonk" (DJ Sqrltail_'s acorn): a jagged nine-pointed burst, its edge an orange outline, the
		// fill bright toward the edge and hollow in the middle; `spin` (fixed for each) tilts it
		float ang = atan(p.y, p.x);
		float tri = abs(fract(ang * 9.0 / 6.2832 + 0.25) - 0.5) * 2.0;
		float rs = 0.5 + 0.36 * pow(tri, 1.4) + 0.04 * sin(ang * 5.0 + spin * 3.0);
		float d = r - rs;
		float edge = 1.0 - smoothstep(0.025, 0.055, abs(d + 0.035));
		float fill = (1.0 - smoothstep(-0.03, 0.0, d)) * smoothstep(0.12, 0.45, r) * 0.55;
		a = max(edge, fill);
		k16 = edge;
		a *= 1.0 - smoothstep(0.92, 1.0, r);
	} else {
		float ang = atan(p.y, p.x);
		float rays = pow(abs(cos(ang * 4.0)), 24.0) * 0.9 + pow(abs(cos(ang * 4.0 + 0.39)), 40.0) * 0.6;
		a = rays * (1.0 - smoothstep(0.15, 1.0, r)) + pow(max(0.0, 1.0 - r * 2.2), 2.0);
	}
	vec3 c = col.rgb;
	if (shape == 1 || shape == 5 || shape == 6 || shape == 8 || shape == 15) {
		c = mix(c, vec3(1.0), clamp(1.0 - r * 3.0, 0.0, 1.0));
	} else if (shape == 14) {
		c = mix(c, vec3(1.0, 0.96, 0.85), 0.35 * (1.0 - smoothstep(0.0, 0.08, abs(length(vec2(p.x, p.y * 1.08 - 0.04)) - 0.56))));
	} else if (shape == 16) {
		c = mix(c, vec3(0.68, 0.82, 1.0), smoothstep(0.3, 0.9, k16) * 0.6);
	} else if (shape == 17) {
		float sheen = exp(-pow(abs((p.x + p.y) * 2.2 - 0.5), 2.0) * 3.0) * (1.0 - k16);
		c = mix(c * 0.62, c * 1.15 + 0.08, clamp(k16, 0.0, 1.0)) + vec3(0.18) * sheen;
	} else if (shape == 19) {
		c = mix(mix(vec3(1.0, 0.98, 0.9), c, smoothstep(0.2, 0.6, r)), vec3(1.0, 0.42, 0.06), k16);
	} else if (shape == 9 || shape == 10) {
		// white-gold at the heart, the colour in the middle, crimson at the flames' ends
		c = mix(vec3(1.0, 0.97, 0.86), c, smoothstep(0.02, 0.4, r));
		c = mix(c, vec3(0.92, 0.2, 0.07), smoothstep(0.5, 0.98, r));
	} else if (shape == 7) {
		vec3 rb = 0.62 + 0.38 * cos(6.2832 * (atan(p.y, p.x) / 6.2832 + r * 0.6 + vec3(0.0, 0.33, 0.67)));
		c *= mix(vec3(1.0), rb * 1.2, smoothstep(0.1, 0.55, r));
	} else if (shape >= 11 && shape <= 13) {
		// the rainbow's order across a band: red at its outer edge, violet at its inner (made linear here, once)
		vec2 band = shape == 11 ? vec2(0.64, 0.36) : (shape == 12 ? vec2(0.95, 0.63) : vec2(0.95, 0.56));
		vec3 rbw = pow(spec((band.x - r) / (band.x - band.y)), vec3(2.2)) * 1.1;
		c = shape == 11 ? mix(vec3(1.0), rbw, smoothstep(0.33, 0.4, r) * (1.0 - smoothstep(0.64, 0.72, r))) : rbw;
		c = mix(c, vec3(1.0), clamp(1.0 - r * 3.5, 0.0, 1.0));
	}
	ALBEDO = c * boost;
	ALPHA = clamp(a * col.a * fade, 0.0, 1.0);
}
"""

const PLAIN_SPRITE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float boost = 1.1;
uniform int shape = 0;
uniform bool face_cam = true;
varying flat float fade;
varying flat float par;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float hh(vec2 c) {
	uvec2 u = uvec2(ivec2(c) + ivec2(65536));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h) / 4294967295.0;
}
float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	vec3 mx = MODEL_MATRIX[0].xyz;
	float s = max(length(mx), 1e-7);
	par = clamp(length(MODEL_MATRIX[1].xyz) / s, 0.01, 1.0);
	fade = clamp(length(MODEL_MATRIX[2].xyz) / s, 0.0, 1.0);
	if (face_cam) {
		vec2 t = length(mx.xy) > 1e-7 ? normalize(mx.xy) : vec2(1.0, 0.0);
		MODELVIEW_MATRIX = mat4(vec4(t * s, 0.0, 0.0), vec4(-t.y * s, t.x * s, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0),
				VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	} else {
		VERTEX.y /= par;
	}
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(p);
	float ang = atan(p.y, p.x);
	float a = 0.0;
	vec3 c = col.rgb;
	if (shape == 0) {
		a = 1.0 - smoothstep(0.0, 1.0, r);
		a *= a;
	}
$SHAPES
	ALBEDO = c * boost;
	ALPHA = clamp(a * col.a * fade, 0.0, 1.0);
}
"""

const RIBBON_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 col2 : source_color = vec4(1.0);
uniform float boost = 1.6;
uniform int style = 0;
instance uniform float fade = 1.0;

float h1(float x) { return fract(sin(x * 91.7) * 43758.5453); }
// the Prismatic pair's rainbow (prismatic_fiend_head.gd rainbow_code()), as seen: 0 red .. 1 violet
vec3 spec(float t) {
	float h = clamp(t, 0.0, 1.0) * 0.8;
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
// the Stained-glass Saint's jewels, as light: ruby, sapphire, emerald, amber
vec3 jewel_light(float i) {
	float k = mod(i, 4.0);
	return k < 0.5 ? vec3(1.0, 0.16, 0.28) : (k < 1.5 ? vec3(0.2, 0.42, 1.0) : (k < 2.5 ? vec3(0.12, 0.85, 0.42) : vec3(1.0, 0.6, 0.12)));
}
// the Rainbow Keeper's six colours (rainbow_keeper_head.gd RAINBOW_CODE; rainbow_bubble.gd KEEPER_CODE), as seen:
// t 0 cherry red .. 1 violet, smooth between the stops
vec3 keeper(float t) {
	vec3 s[6] = vec3[6](vec3(0.93, 0.11, 0.13), vec3(1.0, 0.54, 0.13), vec3(1.0, 0.83, 0.16), vec3(0.32, 0.8, 0.36),
			vec3(0.17, 0.6, 1.0), vec3(0.6, 0.34, 0.96));
	float x = clamp(t, 0.0, 1.0) * 5.0;
	int i = min(int(x), 4);
	return mix(s[i], s[i + 1], smoothstep(0.0, 1.0, x - float(i)));
}

void fragment() {
	float t = UV.x;
	float v = UV.y * 2.0 - 1.0;
	float a = 1.0 - v * v;
	vec3 c = mix(col.rgb, col2.rgb, t);
	if (style == 1) {
		float core = exp(-v * v * 30.0);
		c = mix(c, vec3(1.0), core * (1.0 - t));
		float cell = floor(t * 16.0);
		float lx = (fract(t * 16.0) - 0.5) * 0.35;
		float ly = v - (h1(cell * 3.1) * 1.2 - 0.6);
		float tw = step(0.55, h1(cell + floor(TIME * 15.0) * 3.7)) * exp(-(lx * lx + ly * ly) * 60.0);
		a = a * 0.45 + core * 0.6 + tw;
		c = mix(c, vec3(1.0), tw * 0.7);
	} else if (style == 2) {
		float wv = v + sin(t * 22.0 - TIME * 25.0) * 0.35 * t;
		float core = exp(-wv * wv * 25.0);
		a = max(1.0 - wv * wv, 0.0) * 0.6 + core * 0.5;
		c = mix(c, vec3(1.0), core * 0.6);
	} else if (style == 3) {
		float lines = 0.0;
		for (int i = 0; i < 5; i++) {
			float y = -0.68 + float(i) * 0.34;
			lines += exp(-pow(abs((v - y) * 16.0), 2.0));
		}
		a = a * 0.15 + lines * 0.95;
	} else if (style == 4) {
		float s = 0.5 + 0.5 * sin(v * 9.0 + t * 6.0 + sin(t * 13.0) * 1.5);
		a = a * (0.2 + 0.4 * s);
	} else if (style == 5) {
		float b = 0.5 + 0.5 * sin(v * 3.5 + t * 16.0 - TIME * 14.0);
		a = a * (0.3 + 0.7 * b);
		c = mix(c, vec3(1.0), b * b * 0.35);
	} else if (style == 6) {
		// Pixie Dust: a soft pastel band drifting through lilac, pink, mint and gold, glitter twinkling all through it
		float hue = fract(t * 1.6 - TIME * 0.5);
		vec3 pastel = 0.74 + 0.26 * cos(6.2832 * (hue + vec3(0.0, 0.33, 0.67)));
		c = mix(col.rgb, pastel, 0.6);
		vec2 g = vec2(t * 34.0, v * 4.0 + 4.0);
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 7.3 + cell.y * 31.1);
		vec2 f = fract(g) - 0.5 - (vec2(h1(rnd * 13.1), h1(rnd * 7.7)) - 0.5) * 0.6;
		float tw = step(0.7, h1(cell.x * 3.7 + cell.y * 11.3 + floor(TIME * 12.0 + rnd * 5.0)));
		float spark = tw * exp(-(f.x * f.x * 60.0 + f.y * f.y * 110.0)) * (0.6 + 0.4 * rnd);
		a = (1.0 - v * v) * 0.35 * (1.0 - t * 0.5) + spark;
		c = mix(c, vec3(1.0), spark * 0.8);
	} else if (style == 7) {
		// Stained-glass Saint: a band of coloured light, pane after pane of ruby, sapphire, emerald and amber, a pale
		// streak down its middle and glints of light in it
		float g = t * 7.0 + TIME * 1.5;
		float k = floor(g);
		vec3 c0 = jewel_light(k);
		vec3 c1 = jewel_light(k + 1.0);
		c = mix(c0, c1, smoothstep(0.7, 1.0, fract(g)));
		float core = exp(-v * v * 16.0);
		c = mix(c, vec3(1.0, 0.95, 0.9), core * 0.3 * (1.0 - t));
		float cell = floor(t * 18.0);
		float lx = (fract(t * 18.0) - 0.5) * 0.35;
		float ly = v - (h1(cell * 3.1) * 1.2 - 0.6);
		float tw = step(0.6, h1(cell + floor(TIME * 12.0) * 3.7)) * exp(-(lx * lx + ly * ly) * 50.0);
		a = (1.0 - v * v) * 0.5 + core * 0.35 + tw;
		c = mix(c, vec3(1.0), tw * 0.5);
	} else if (style == 9) {
		// Rising Phoenix: a ribbon of fire, tongues flickering along its edges, white-gold down its middle near the head,
		// burning down to crimson toward the tail
		float fl = 0.5 + 0.5 * sin(t * 38.0 - TIME * 28.0 + v * 2.5) * sin(t * 21.0 + TIME * 15.0);
		float wide = (1.0 - t * 0.55) * (0.5 + 0.5 * fl);
		float body = 1.0 - smoothstep(wide * 0.55, wide, abs(v));
		float core = exp(-v * v * 16.0);
		c = mix(col.rgb, col2.rgb, smoothstep(0.0, 0.7, t + (1.0 - fl) * 0.2));
		c = mix(c, vec3(1.0, 0.95, 0.8), core * (1.0 - t) * 0.6);
		a = body * 0.7 + core * 0.35 * (1.0 - t * 0.5);
	} else if (style == 10) {
		// Prismatic Seraph: its white light splitting into a rainbow behind it, as through a prism: white and narrow at
		// the head, fanning out into the colours side by side (red at one edge, violet at the other) toward the tail, a
		// shimmer running back along it and glints of light in it
		float sp = smoothstep(0.0, 0.4, t);
		float x = v / mix(0.3, 1.0, sp);
		float band = 1.0 - smoothstep(0.78, 1.0, abs(x));
		vec3 rbw = pow(spec(x * 0.5 + 0.5), vec3(2.2));
		float sh = 0.85 + 0.15 * sin(t * 30.0 - TIME * 18.0);
		c = mix(vec3(1.0, 0.97, 1.0), rbw * 1.2 * sh, smoothstep(0.03, 0.32, t));
		float core = exp(-v * v * 40.0) * (1.0 - sp);
		float cell = floor(t * 18.0);
		float lx = (fract(t * 18.0) - 0.5) * 0.35;
		float ly = v - (h1(cell * 3.1) * 1.2 - 0.6);
		float tw = step(0.62, h1(cell + floor(TIME * 12.0) * 3.7)) * exp(-(lx * lx + ly * ly) * 55.0);
		a = band * mix(0.85, 0.65, t) + core * 0.4 + tw;
		c = mix(c, vec3(1.0), clamp(tw * 0.6 + core * 0.5, 0.0, 1.0));
	} else if (style == 11) {
		// Pegasus Maiden: a flowing mane of pastel light, four strands (lilac, pink, aqua, pale gold) rippling along it
		// and fanning out toward the tail, pearl-white at the head, glitter twinkling through
		float x = v + sin(t * 9.0 - TIME * 10.0) * 0.22 * t;
		float strands = 0.0;
		vec3 sc = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			float y = (-0.6 + float(i) * 0.4) * mix(0.45, 1.0, smoothstep(0.0, 0.5, t)) + sin(t * 14.0 + float(i) * 1.7 - TIME * 7.0) * 0.1 * t;
			float k = exp(-pow(abs((x - y) * 6.5), 2.0));
			vec3 pc = i == 0 ? vec3(0.86, 0.72, 1.0) : (i == 1 ? vec3(1.0, 0.72, 0.9) : (i == 2 ? vec3(0.62, 0.96, 0.94) : vec3(1.0, 0.88, 0.55)));
			strands += k;
			sc += pc * k;
		}
		c = mix(vec3(1.0, 0.97, 0.99), sc / max(strands, 0.001), smoothstep(0.0, 0.08, t));
		vec2 g = vec2(t * 30.0, v * 4.0 + 4.0);
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 7.3 + cell.y * 31.1);
		vec2 f = fract(g) - 0.5 - (vec2(h1(rnd * 13.1), h1(rnd * 7.7)) - 0.5) * 0.6;
		float tw = step(0.72, h1(cell.x * 3.7 + cell.y * 11.3 + floor(TIME * 12.0 + rnd * 5.0)));
		float spark = tw * exp(-(f.x * f.x * 60.0 + f.y * f.y * 110.0)) * (0.6 + 0.4 * rnd);
		a = clamp(strands, 0.0, 1.0) * 0.72 + (1.0 - v * v) * 0.12 + spark;
		c = mix(c, vec3(1.0), spark * 0.8);
	} else if (style == 12) {
		// Lantern Guide: a soft warm haze of lantern light, a golden thread down its middle, sparks flickering in it
		float x = v + sin(t * 10.0 - TIME * 6.0) * 0.15 * t;
		float core = exp(-x * x * 26.0);
		c = mix(col.rgb, col2.rgb, smoothstep(0.0, 0.85, t));
		c = mix(c, vec3(1.0, 0.92, 0.72), core * (1.0 - t) * 0.7);
		vec2 g = vec2(t * 22.0, v * 3.0 + 3.0);
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 5.1 + cell.y * 17.3);
		vec2 f = fract(g) - 0.5 - (vec2(h1(rnd * 11.3), h1(rnd * 5.9)) - 0.5) * 0.6;
		float tw = step(0.62, h1(cell.x * 2.9 + cell.y * 13.7 + floor(TIME * 9.0 + rnd * 4.0)));
		float spark = tw * exp(-(f.x * f.x + f.y * f.y) * 45.0);
		a = max(1.0 - x * x, 0.0) * 0.32 + core * 0.45 + spark * 0.9;
		c = mix(c, vec3(1.0, 0.95, 0.8), spark * 0.6);
	} else if (style == 13) {
		// Veiled Warden: a deep-blue arcane band, two strands of brighter blue light braiding along it, glints kindling
		float ph = t * 15.0 - TIME * 9.0;
		float s1 = v - sin(ph) * 0.5;
		float s2 = v + sin(ph) * 0.5;
		float strands = exp(-s1 * s1 * 38.0) + exp(-s2 * s2 * 38.0);
		c = mix(vec3(0.0, 0.025, 0.12), col.rgb * 1.25, clamp(strands, 0.0, 1.0));
		float core = exp(-v * v * 14.0) * (1.0 - t);
		c = mix(c, vec3(0.72, 0.85, 1.0), core * 0.45);
		float cell = floor(t * 18.0);
		float lx = (fract(t * 18.0) - 0.5) * 0.35;
		float ly = v - (h1(cell * 3.1) * 1.2 - 0.6);
		float tw = step(0.64, h1(cell + floor(TIME * 10.0) * 3.7)) * exp(-(lx * lx + ly * ly) * 55.0);
		a = (1.0 - v * v) * 0.5 + strands * 0.45 + core * 0.3 + tw;
		c = mix(c, vec3(0.8, 0.9, 1.0), tw * 0.7);
	} else if (style == 14) {
		// Alchemist: a wisp of the potion's vapour curling behind it, paling toward the tail, little bubbles in it
		float x = v + sin(t * 12.0 - TIME * 7.0) * 0.3 * t;
		float body = exp(-x * x * 4.0);
		c = mix(col.rgb, mix(col.rgb, col2.rgb, 0.65), smoothstep(0.0, 0.8, t));
		vec2 g = vec2(t * 34.0, v * 2.0 + 2.0);
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 5.7 + cell.y * 19.1);
		vec2 f = fract(g) - 0.5 - (vec2(h1(rnd * 9.7), h1(rnd * 4.3)) - 0.5) * 0.4;
		float br = 0.16 + 0.12 * rnd;
		float bub = step(0.82, rnd) * (exp(-pow(abs((length(f) - br) * 20.0), 2.0)) + 0.25 * step(length(f), br));
		a = body * 0.5 * (1.0 - 0.3 * t) + bub * 0.85 * (1.0 - t);
		c = mix(c, vec3(1.0), bub * 0.45);
	} else if (style == 15) {
		// DJ Sqrltail_: a soft haze of Dutch orange with a waveform running down it, swelling on every beat (~128 a minute)
		float beat = pow(1.0 - fract(TIME * 2.133), 3.0);
		float amp = (0.25 + 0.45 * beat) * (0.4 + 0.6 * sin(t * 3.14159));
		float wv = v - sin(t * 38.0 - TIME * 16.0) * amp * (0.6 + 0.4 * sin(t * 9.0 + 1.3));
		float line = exp(-wv * wv * 70.0);
		float haze = exp(-v * v * 3.5);
		c = mix(col.rgb, col2.rgb, smoothstep(0.0, 0.9, t));
		c = mix(c, vec3(1.0, 0.93, 0.8), line * 0.55);
		a = haze * 0.32 + line * (0.55 + 0.35 * beat);
	} else if (style == 16) {
		// Doom Herald (herald_dagger.gd): a smoky band of royal violet, a fine gold thread along each edge, his runes
		// (a crescent round a dot: curves and dots only) glowing cold blue down its middle; all steady, nothing flickers.
		// Seen too small to draw, the runes fade to a soft line.
		float haze = exp(-v * v * 2.2);
		c = mix(col.rgb, col2.rgb, smoothstep(0.0, 0.8, t));
		float gold = exp(-pow(abs((abs(v) - 0.72) * 13.0), 2.0)) * (1.0 - smoothstep(0.3, 0.9, t));
		float g = t * 16.0;
		float k = floor(g);
		vec2 q = vec2((fract(g) - 0.5) * 2.5, v * 2.0);
		float gap = h1(k * 3.7 + 1.3) * 6.2832;
		float dd = abs(sin((atan(q.y, q.x) - gap) * 0.5)) * 2.0;
		float ring = (1.0 - smoothstep(0.07, 0.13, abs(length(q) - 0.4))) * smoothstep(0.5, 0.75, dd);
		float dt = 1.0 - smoothstep(0.08, 0.14, length(q - 0.4 * vec2(cos(gap), sin(gap))));
		float rune = max(ring, dt) * (1.0 - mod(k, 2.0)) * smoothstep(0.03, 0.08, t) * (1.0 - smoothstep(0.55, 0.95, t));
		rune = mix(rune, 0.3 * exp(-v * v * 10.0) * (1.0 - smoothstep(0.55, 0.95, t)), smoothstep(0.15, 0.4, fwidth(g)));
		c = mix(c, vec3(1.0, 0.8, 0.42), clamp(gold, 0.0, 1.0));
		c = mix(c, vec3(0.62, 0.82, 1.0), clamp(rune * 0.8, 0.0, 1.0));
		a = haze * 0.42 + gold * 0.5 + rune * 0.6;
	} else if (style == 17) {
		// Rainbow Keeper (rainbow_bubble.gd): a soft pastel band of her rainbow, the six colours side by side across it
		// (cherry at one edge, violet at the other), pearly white at the head, gently wavering, little bubble rings
		// drifting in it (as the Alchemist's)
		float x = v + sin(t * 8.0 - TIME * 5.0) * 0.16 * t;
		float band = 1.0 - smoothstep(0.72, 1.0, abs(x));
		vec3 rb = mix(keeper(x * 0.5 + 0.5), vec3(1.0), 0.38);
		c = pow(max(mix(vec3(1.0), rb, smoothstep(0.0, 0.12, t)), vec3(0.0)), vec3(2.2));
		vec2 g = vec2(t * 30.0, v * 2.0 + 2.0);
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 5.7 + cell.y * 19.1);
		vec2 f = fract(g) - 0.5 - (vec2(h1(rnd * 9.7), h1(rnd * 4.3)) - 0.5) * 0.4;
		float br = 0.16 + 0.12 * rnd;
		float bub = step(0.8, rnd) * (exp(-pow(abs((length(f) - br) * 20.0), 2.0)) + 0.2 * step(length(f), br));
		a = band * 0.55 * (1.0 - 0.3 * t) + bub * 0.8 * (1.0 - t);
		c = mix(c, vec3(1.0), bub * 0.5);
	} else if (style == 18) {
		// Sugarwing Seraph (rolling_pin.gd): a soft trail of flour, powdery white down its middle blushing to her pink
		// (col2) at its edges and toward the tail, breaking into puffs as it goes (smooth waves, no lattice noise), the
		// odd rainbow sprinkle tumbling in it
		float lump = 0.5 + 0.5 * sin(t * 21.0 + sin(t * 7.0 - TIME * 2.0) * 2.0) * sin(v * 2.5 + t * 11.0 + TIME * 1.3);
		float wide = 1.0 - smoothstep(mix(0.55, 0.95, lump), 1.0, abs(v));
		float core = exp(-v * v * 5.0);
		c = mix(vec3(1.0, 0.98, 0.95), col2.rgb, clamp(smoothstep(0.25, 0.95, abs(v)) * 0.7 + t * 0.6, 0.0, 1.0));
		vec2 g = vec2(t * 26.0, v * 3.0 + 3.0);
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 7.9 + cell.y * 23.3);
		vec2 f = fract(g) - 0.5 - (vec2(h1(rnd * 11.7), h1(rnd * 6.1)) - 0.5) * 0.5;
		float th = rnd * 31.0 + TIME * 6.0;
		vec2 fr = vec2(cos(th) * f.x + sin(th) * f.y, -sin(th) * f.x + cos(th) * f.y);
		float spr = step(0.86, rnd) * (1.0 - smoothstep(0.02, 0.06, length(vec2(max(abs(fr.x) - 0.12, 0.0), fr.y)) - 0.05));
		vec3 sc = pow(max(keeper(fract(rnd * 7.3)), vec3(0.0)), vec3(2.2));
		a = (wide * (0.3 + 0.25 * lump) + core * 0.25) * (1.0 - 0.25 * t) + spr * 0.9 * (1.0 - t);
		c = mix(c, sc, spr);
	} else if (style == 19) {
		// Harpist (harp_note.gd): five golden staff lines waving gently as they stream back, little notes sitting on them;
		// seen too small to draw, the lines run together into a soft band
		float bend = (sin(t * 9.0 - TIME * 1.6) * 0.15 + sin(t * 4.0 + TIME * 0.9) * 0.08) * smoothstep(0.0, 0.35, t);
		float w = max(0.045, fwidth(v) * 0.7);
		float lines = 0.0;
		for (int i = 0; i < 5; i++) {
			float dv = (v - (-0.56 + float(i) * 0.28) * mix(1.0, 0.8, t) - bend) / w;
			lines += exp(-dv * dv);
		}
		lines = min(lines * 0.045 / w, 1.0);
		float g = t * 8.0;
		float k = floor(g);
		float at = (-0.56 + floor(h1(k * 5.3 + 2.0) * 5.0) * 0.28) * mix(1.0, 0.8, t) + bend;
		vec2 q = vec2((fract(g) - 0.5) * 2.2, v - at);   // (in half ribbon widths, near enough)
		vec2 e = vec2(q.x * 0.94 + q.y * 0.34, -q.x * 0.34 + q.y * 0.94);
		float note = 1.0 - smoothstep(0.75, 1.15, length(e / vec2(0.19, 0.13)));
		note = max(note, (1.0 - smoothstep(0.015, 0.05, abs(q.x - 0.16))) * step(0.0, q.y) * (1.0 - smoothstep(0.55, 0.62, q.y)));
		note *= step(0.35, h1(k * 9.1 + 0.7)) * smoothstep(0.05, 0.12, t);
		c = mix(col.rgb, col2.rgb, max(t, note * 0.7));
		a = exp(-v * v * 3.0) * 0.14 + lines * 0.62 + note * 0.95;
	} else if (style == 20) {
		// Moon Priestess (moon_crescent.gd): a soft night-blue band, a fine silver thread along its middle, stardust lying in
		// it (each speck steady: they stream back with the band and thin out, none of them blinks)
		float haze = exp(-v * v * 3.0);
		float thread = exp(-pow(abs((v - sin(t * 7.0 - TIME * 1.2) * 0.22 * t) * 9.0), 2.0));
		c = mix(col.rgb, col2.rgb, smoothstep(0.0, 0.7, t));
		float dust = 0.0;
		for (int i = 0; i < 2; i++) {
			vec2 g = vec2(t * (22.0 + 13.0 * float(i)), v * (2.0 + float(i)) + 8.0);
			vec2 cell = floor(g);
			float rnd = h1(cell.x * 6.1 + cell.y * 17.3 + float(i) * 4.7);
			vec2 f = (fract(g) - 0.5 - (vec2(h1(rnd * 9.7), h1(rnd * 4.3)) - 0.5) * 0.5) * vec2(1.0, 1.0 / (0.5 + 0.25 * float(i)) * 0.55);
			dust += step(0.45, rnd) * exp(-dot(f, f) * (90.0 - 40.0 * rnd)) * (0.5 + 0.5 * rnd);
		}
		dust *= 1.0 - smoothstep(0.7, 1.0, abs(v));
		c = mix(c, vec3(0.86, 0.9, 1.0), clamp(thread * 0.5 * (1.0 - t) + dust, 0.0, 1.0));
		a = haze * 0.42 + thread * 0.3 * (1.0 - t) + dust * 0.85;
	} else if (style == 21) {
		// Night-shift Guardian (coffee_cup.gd): two wisps of steam winding round each other and widening, a few drops of
		// coffee strung out along them
		float w1 = v - sin(t * 10.0 - TIME * 1.8) * 0.42 * smoothstep(0.0, 0.4, t);
		float w2 = v + sin(t * 8.0 - TIME * 1.4 + 0.8) * 0.45 * smoothstep(0.0, 0.4, t);
		float st = exp(-w1 * w1 * mix(16.0, 5.0, t)) * 0.5 + exp(-w2 * w2 * mix(20.0, 6.0, t)) * 0.4;
		st *= 1.0 - smoothstep(0.75, 1.0, abs(v));
		vec2 g = vec2(t * 13.0, v * 1.5 + 7.5);   // (three rows, none cut off at an edge)
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 4.9 + cell.y * 21.7);
		vec2 f = (fract(g) - 0.5 - (vec2(h1(rnd * 8.7), h1(rnd * 5.3)) - 0.5) * 0.4) * vec2(1.3, 0.67);
		f.x *= 0.75;
		float drop = step(0.62, rnd) * (1.0 - smoothstep(0.06 + 0.05 * rnd, 0.1 + 0.05 * rnd, length(f)));
		c = mix(vec3(0.86, 0.87, 0.9), col2.rgb, drop);
		a = st * 0.75 * smoothstep(0.03, 0.2, t) + drop * 0.95 * (1.0 - t * 0.5);   // (clear of the cup, seen from behind)
	} else if (style == 22) {
		// Heaven's Road Captain (chrome_wheel.gd): pale tyre smoke breaking into puffs, his tyre's tread printed down the
		// middle of it and fading as the smoke spreads (too small to draw, the tread is an even grey)
		float lump = 0.5 + 0.5 * sin(t * 19.0 + sin(t * 6.0 - TIME * 1.6) * 2.0) * sin(v * 2.3 + t * 9.0 + TIME * 1.1);
		float wide = 1.0 - smoothstep(mix(0.5, 0.95, lump), 1.0, abs(v));
		float g = t * 26.0 + abs(v) * 1.5;
		float tr = smoothstep(0.32, 0.42, abs(fract(g) - 0.5) * 2.0);
		tr = mix(tr, 0.6, smoothstep(0.25, 0.6, fwidth(g))) * (1.0 - smoothstep(0.26, 0.32, abs(v))) * smoothstep(0.03, 0.05, abs(v));
		tr *= 1.0 - smoothstep(0.1, 0.65, t);
		c = mix(vec3(0.84, 0.86, 0.9), col2.rgb, t);
		c = mix(c, vec3(0.03, 0.03, 0.035), tr * 0.85);
		a = (wide * (0.3 + 0.2 * lump) + tr * 0.5) * smoothstep(0.03, 0.2, t);   // (clear of the wheel, seen from behind)
	} else if (style == 23) {
		// Disco Angel (mirror_ball.gd): a faint lilac band with soft pastel spots of light lying in it, steady: they stream
		// back with it, none of them blinks
		vec2 g = vec2(t * 13.0, v * 1.5 + 7.5);   // (three rows, none cut off at an edge)
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 8.3 + cell.y * 13.9);
		vec2 f = (fract(g) - 0.5 - (vec2(h1(rnd * 7.7), h1(rnd * 3.9)) - 0.5) * 0.3) * vec2(1.18, 0.67);
		float spot = step(0.3, rnd) * (1.0 - smoothstep(0.09, 0.24 + 0.05 * rnd, length(f)));
		vec3 pastel = pow(0.8 + 0.2 * cos(6.2832 * (h1(rnd * 5.1) + vec3(0.0, 0.33, 0.67))), vec3(2.2));
		c = mix(mix(col.rgb, col2.rgb, smoothstep(0.0, 0.5, t)), pastel, spot);
		a = exp(-v * v * 3.0) * 0.2 + spot * 0.6;
	} else if (style == 24) {
		// Snow Angel (snowball.gd): powder snow blowing off it, white going ice blue, loose flakes in it
		float lump = 0.5 + 0.5 * sin(t * 23.0 + sin(t * 8.0 - TIME * 1.7) * 2.0) * sin(v * 2.6 + t * 10.0 + TIME * 1.2);
		float wide = 1.0 - smoothstep(mix(0.45, 0.95, lump), 1.0, abs(v));
		vec2 g = vec2(t * 20.0, v * 2.0 + 6.0);
		vec2 cell = floor(g);
		float rnd = h1(cell.x * 7.1 + cell.y * 19.9);
		vec2 f = (fract(g) - 0.5 - (vec2(h1(rnd * 9.1), h1(rnd * 6.7)) - 0.5) * 0.5) * vec2(0.92, 0.5);
		float fa = atan(f.y, f.x) + rnd * 6.0;
		float flake = step(0.5, rnd) * (1.0 - smoothstep(0.05, 0.1, length(f) * (1.0 + 0.55 * abs(sin(fa * 3.0)))));
		c = mix(mix(vec3(0.93, 0.97, 1.0), col2.rgb, clamp(t * 0.8 + abs(v) * 0.35, 0.0, 1.0)), vec3(1.0), flake);
		a = (wide * (0.26 + 0.24 * lump) + exp(-v * v * 6.0) * 0.2 * (1.0 - t)) * smoothstep(0.03, 0.18, t) + flake * 0.85;
	} else if (style == 25) {
		// Master Crafter (circuit_block.gd): the circuit it lays in the air: five lit lines, each jogging aside at 45 degrees and
		// ending in a round stud, on a thin dark red haze. They lie still in the band; the light runs back along them, slowly
		vec2 q = vec2(t * 2.8, v * 0.18 * (1.0 - 0.55 * t));     // (metres)
		// each line: how far aside it starts and ends, where it jogs, where it stops
		vec4 ln[5] = vec4[5](vec4(0.0, 0.05, 0.62, 2.3), vec4(-0.035, -0.095, 0.26, 1.25), vec4(0.04, 0.115, 0.16, 0.95),
				vec4(0.05, 0.012, 1.0, 1.7), vec4(0.0, -0.055, 0.95, 1.95));
		float px = fwidth(v) * 0.18;
		float ink = 0.0;
		float lit = 0.0;
		for (int i = 0; i < 5; i++) {
			vec4 l = ln[i];
			float from = i > 2 ? l.z - 0.02 : 0.0;                    // (the last two branch off the first)
			vec2 jog = vec2(abs(l.y - l.x), l.y - l.x);
			float k = clamp(dot(q - vec2(l.z, l.x), jog) / dot(jog, jog), 0.0, 1.0);
			float d = length(q - vec2(min(q.x, l.z), l.x));           // (straight, aside, straight again: the nearest of the three)
			d = min(d, length(q - vec2(l.z, l.x) - jog * k));
			d = min(d, length(q - vec2(max(q.x, l.z + jog.x), l.y)));
			float w = max(0.0052, px * 0.7);
			float line = (1.0 - smoothstep(w, w + max(px, 0.002), d)) * step(from, q.x) * step(q.x, l.w);
			float stud = 1.0 - smoothstep(0.013, 0.013 + max(px, 0.003), length(q - vec2(l.w, l.y)));
			float on = max(line, stud);
			ink = max(ink, on);
			lit = max(lit, on + exp(-d * d * 3500.0) * 0.4 * step(from, q.x) * step(q.x, l.w));
		}
		float run = exp(-pow(abs((fract(q.x * 0.55 - TIME * 0.75) - 0.5) * 5.0), 2.0));
		c = mix(mix(col.rgb, col2.rgb, smoothstep(0.0, 0.8, t)), vec3(0.95, 0.13, 0.07), ink * (0.2 + 0.6 * run) * (1.0 - 0.6 * t));
		a = exp(-v * v * 3.4) * 0.16 + lit * (0.72 + 0.28 * run) * smoothstep(0.02, 0.07, t);
	} else if (style == 26) {
		// The Oddest Cadet (synth_wave.gd): the note it plays, drawn out in the air: a clean amber sine line, a fainter cyan
		// harmonic at twice its pitch and a pink one at three times, each its own way about the middle. All of them grow out of
		// the ball; the wave runs back along the line, slowly
		float hw = 0.2 * (1.0 - 0.55 * t);                          // (half the band, metres)
		vec2 q = vec2(t * 3.0, v * hw);
		float px = fwidth(v) * hw + 1e-5;
		float grow = smoothstep(0.02, 0.24, t);
		// each line: how far it swings (of half the band), waves a metre, how fast they run, its half thickness (m)
		vec4 ln[3] = vec4[3](vec4(0.66, 1.15, 0.8, 0.0085), vec4(0.42, 2.3, 1.1, 0.0046), vec4(0.3, 3.45, -0.9, 0.004));
		vec3 ink[3] = vec3[3](col.rgb, vec3(0.062, 0.716, 0.823), vec3(1.0, 0.212, 0.392));
		vec3 sum = vec3(0.0);
		float on = 0.0;
		for (int i = 0; i < 3; i++) {
			vec4 l = ln[i];
			float ph = 6.2832 * (q.x * l.y - TIME * l.z) + float(i) * 1.7;
			float am = l.x * hw * grow;
			float sl = am * 6.2832 * l.y * cos(ph);
			float d = abs(q.y - am * sin(ph)) / sqrt(1.0 + sl * sl);
			float w = max(l.w, px * 0.7);
			float line = (1.0 - smoothstep(w * 0.7, w + max(px, 0.003), d)) * min(l.w / w + 0.25, 1.0);
			float soft = exp(-d * d * (i == 0 ? 1500.0 : 5000.0)) * (i == 0 ? 0.34 : 0.2);
			float e = (line + soft * (1.0 - line)) * (i == 0 ? 1.0 : 0.62) * (i == 0 ? 1.0 : smoothstep(0.08, 0.3, t));
			sum += mix(ink[i], vec3(1.0, 0.94, 0.82), line * (i == 0 ? 0.12 : 0.05) * (1.0 - t)) * e;
			on += e;
		}
		c = sum / max(on, 1e-3) * 0.85;
		a = min(on, 1.0) * (1.0 - smoothstep(0.93, 1.0, abs(v)));
	} else if (style == 27) {
		// The Blessed Djinn (arc_spark.gd): a weld laid on the air: white-blue at the arc, cooling to orange and dull red behind, in
		// overlapping beads, each a little crescent; a soft heat round it
		float wob = 0.18 * sin(t * 21.0 - TIME * 6.0) * smoothstep(0.05, 0.5, t);
		float y = v * 1.25 + wob;
		float bead = fract(t * 30.0 - TIME * 3.0 + y * y * 0.6);
		float wide = mix(0.5, 0.3, t);
		float body = 1.0 - smoothstep(wide * 0.8, wide, abs(y));
		vec3 hot = mix(vec3(0.75, 0.9, 1.2), vec3(1.1, 0.5, 0.1), smoothstep(0.03, 0.28, t));
		hot = mix(hot, vec3(0.55, 0.07, 0.015), smoothstep(0.35, 0.95, t));
		c = hot * (0.7 + 0.5 * smoothstep(0.1, 0.7, bead));
		a = (body * (0.55 + 0.45 * smoothstep(0.0, 0.35, bead)) + exp(-y * y * 3.5) * 0.28 * (1.0 - body)) * smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.93, 1.0, abs(v)));
	} else if (style == 28) {
		// The Valkyrie (singing_bolt.gd): five fine lines of music waving on the air, fanning out of the bolt, note heads riding them
		float hw = 0.18;
		float px = fwidth(v) * hw + 1e-5;
		float open = smoothstep(0.02, 0.3, t);
		float wave = 0.3 * open * sin(t * 7.5 - TIME * 3.2);
		float y = v - wave;
		float on = 0.0;
		float head = 0.0;
		for (int i = 0; i < 5; i++) {
			float at = (float(i) - 2.0) * 0.26 * open * 0.55;
			float d = abs(y - at) * hw;
			float w = max(0.0016, px * 0.6);
			on += (1.0 - smoothstep(w, w + max(px, 0.0016), d)) * min(0.0016 / w + 0.3, 1.0);
			vec2 q = vec2((fract(t * 2.0 + float(i) * 0.37 - TIME * 0.45) - 0.5) * 1.5, (y - at) * hw);
			head = max(head, 1.0 - smoothstep(0.85, 1.1, length(vec2(q.x * 0.95 + q.y * 0.3, q.y * 0.95 - q.x * 0.3) / vec2(0.027, 0.018))));
		}
		head *= smoothstep(0.1, 0.25, t);
		c = mix(mix(vec3(0.75, 0.9, 1.1), col2.rgb, smoothstep(0.1, 0.9, t)), vec3(0.95, 1.0, 1.15), head);
		a = (min(on, 1.0) * 0.85 + exp(-y * y * 7.0) * 0.12) * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.93, 1.0, abs(v)));
		a = max(a, head);
	} else if (style == 8) {
		// Storm Seraph: a thin line of lightning down its middle, jagging anew many times a second, in a faint glow
		float seg = t * 13.0;
		float f0 = floor(seg);
		float fl = floor(TIME * 24.0);
		float o0 = h1(f0 * 1.7 + fl * 3.3) * 2.0 - 1.0;
		float o1 = h1((f0 + 1.0) * 1.7 + fl * 3.3) * 2.0 - 1.0;
		float off = mix(o0, o1, fract(seg)) * 0.5 * min(1.0, 0.25 + t * 2.0);
		float dv = v - off;
		float core = exp(-dv * dv * 110.0);
		float halo = exp(-dv * dv * 10.0);
		a = core + halo * 0.28 + (1.0 - v * v) * 0.05;
		c = mix(c, vec3(1.0), core * 0.8);
	} else {
		float core = exp(-v * v * 20.0);
		a = a * 0.55 + core * 0.45;
		c = mix(c, vec3(1.0), core * 0.4 * (1.0 - t));
	}
	float start = smoothstep(0.0, 0.05, t);
	ALBEDO = c * boost;
	ALPHA = clamp(a * pow(max(1.0 - t, 0.0), 1.3) * start * fade, 0.0, 1.0);
}
"""

const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
uniform vec4 col : source_color = vec4(0.45, 0.75, 1.0, 1.0);

void vertex() {
	vec3 v = VERTEX;
	float w = sin(TIME * 19.0 + v.y * 7.0) * 0.08 + sin(TIME * 13.0 + v.x * 9.0) * 0.07;
	float tail = max(v.z, 0.0);
	v.xy *= 1.0 + w - 0.6 * smoothstep(0.0, 1.0, tail);
	v.z += tail * tail * 1.3 - w * 0.6;
	VERTEX = v;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float f = pow(1.0 - facing, 2.5);
	ALBEDO = col.rgb * 0.45;
	ROUGHNESS = 0.04;
	SPECULAR = 1.0;
	EMISSION = col.rgb * 0.55 + vec3(0.85, 0.95, 1.0) * f * 1.6;
	ALPHA = 0.55 + f * 0.45;
}
"""

const ORB_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec4 col : source_color = vec4(0.65, 0.35, 1.0, 1.0);
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 p = normalize(lp);
	float lon = atan(p.z, p.x);
	float sw = lon * 3.0 + p.y * 7.0 - TIME * 5.0 + sin(p.y * 4.0 + TIME * 2.0) * 1.2;
	float bands = smoothstep(0.3, 0.95, 0.5 + 0.5 * sin(sw));
	float fine = 0.5 + 0.5 * sin(lon * 9.0 - p.y * 11.0 + TIME * 8.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float core = pow(facing, 5.0);
	float rim = pow(1.0 - facing, 3.0);
	vec3 deep = vec3(0.12, 0.04, 0.3);
	vec3 c = mix(deep, col.rgb * 1.2 + vec3(0.05, 0.1, 0.25), bands);
	c += vec3(0.5, 0.75, 1.0) * fine * bands * 0.35;
	float hot = smoothstep(0.8, 1.0, facing);
	c = mix(c, vec3(1.0, 0.92, 1.0) * 1.6, hot * hot * 0.8);
	c += vec3(0.55, 0.8, 1.0) * rim * 1.2;
	ALBEDO = c * 0.2;
	EMISSION = c * 1.15;
	ROUGHNESS = 0.3;
}
"""

# The Pegasus Maiden's horn (UV.x round it, UV.y 0 base .. 1 tip): pearl, a pearly rainbow (lilac, pink, aqua) where it
# turns away, the groove winding round it gilded, a gold band at its base, the tip shining. Colours as seen, made
# linear once here.
const HORN_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	float ang = UV.x * 6.2832;
	float s = UV.y;
	float ridge = 0.5 + 0.5 * cos(2.0 * ang - s * 6.2832 * 3.5);
	float gold = max(1.0 - smoothstep(0.1, 0.24, ridge), 1.0 - smoothstep(0.06, 0.08, s));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fr = pow(1.0 - facing, 2.0);
	vec3 pearl = mix(lin(vec3(0.99, 0.97, 0.97)), lin(vec3(0.84, 0.81, 0.9)), (1.0 - ridge) * 0.6);
	vec3 sheen = lin(0.78 + 0.22 * cos(6.2832 * (fr * 0.8 + s * 0.7 + vec3(0.0, 0.33, 0.67))));
	vec3 c = mix(pearl, sheen, fr * 0.8);
	vec3 g = lin(vec3(0.94, 0.77, 0.36));
	ALBEDO = mix(c, g, gold);
	METALLIC = gold * 0.8;
	ROUGHNESS = mix(0.28, 0.22, gold);
	float tip = smoothstep(0.7, 1.0, s);
	EMISSION = mix(c * 0.5 + sheen * fr * 0.45, g * 0.75, gold) + lin(vec3(1.0, 0.97, 0.9)) * tip * 1.4;
}
"""

# The Lantern Guide's lantern glass (a six-sided prism round its middle, 0.07 out, 0.14 tall): warm glass with the
# candle behind it, a flame seen through every pane, the posts' shadows at the corners, flickering.
const LANTERN_GLASS_SHADER := """
shader_type spatial;
render_mode cull_back, unshaded;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float k = fract(atan(lp.z, lp.x) / 6.2832 * 6.0 + 1.0);   // across one pane: 0 and 1 at the posts
	float h = lp.y / 0.07;                                      // -1 at the bottom .. 1 at the top
	float cap = step(0.995, abs(h));
	float fl = 0.9 + 0.06 * sin(TIME * 23.0) + 0.05 * sin(TIME * 37.0 + 1.3);
	float fx = (k - 0.5) * 2.0 + 0.06 * sin(TIME * 11.0);
	float fy = h + 0.15;
	float flame = exp(-(fx * fx * 7.0 + max(fy, 0.0) * max(fy, 0.0) * 3.2 + min(fy, 0.0) * min(fy, 0.0) * 22.0)) * fl;
	float glow = exp(-pow(abs(fy * 1.2), 2.0)) * fl;
	vec3 glass = pow(vec3(1.0, 0.78, 0.42), vec3(2.2));
	vec3 hot = pow(vec3(1.0, 0.95, 0.78), vec3(2.2));
	vec3 c = glass * (0.55 + 0.9 * glow) + hot * flame * 2.2;
	ALBEDO = mix(c, glass * 0.5, cap);
}
"""

# The Veiled Warden's orb, thrown (after veiled_warden.gd ORB_SHADER, on a plain sphere): deep blue, a lighter swirl
# turning inside it at two depths, a hot heart, his glow round its rim. Colours as seen (BLUE, glow, glow_hot), made
# linear once here.
const WARDEN_ORB_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 lp;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float swirl(vec3 q, float t) {
	float a = atan(q.z, q.x);
	float h = q.y;
	float s1 = sin(3.0 * a + 5.0 * h - t * 1.7 + 1.6 * sin(t * 0.6 + h * 3.0));
	float s2 = sin(-2.0 * a + 7.0 * h + t * 1.1 + 2.0);
	return 0.5 + 0.35 * s1 + 0.15 * s2;
}
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 blue_col = vec3(0.0, 0.125, 0.333);
	vec3 glow_col = vec3(0.247, 0.525, 1.0);
	vec3 hot_col = vec3(0.831, 0.91, 1.0);
	vec3 q = normalize(lp);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float s_out = swirl(q, TIME * 2.0);
	vec3 qi = vec3(q.x * cos(0.8) - q.z * sin(0.8), q.y, q.x * sin(0.8) + q.z * cos(0.8));
	float s_in = swirl(qi * 1.3, -TIME * 1.6 + 3.0);
	float band = smoothstep(0.62, 0.95, s_out) * 0.8 + smoothstep(0.7, 1.0, s_in) * 0.6 * facing;
	float core = pow(facing, 2.5);
	vec3 lighter = mix(blue_col, glow_col, 0.55);
	vec3 c = mix(blue_col, lighter, band * 0.8);
	c = mix(c, hot_col, core * 0.35 + band * core * 0.3);
	ALBEDO = L(blue_col) * 0.4;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	float pulse = 0.85 + 0.15 * sin(TIME * 2.1);
	EMISSION = L(c) * (1.6 + 2.4 * core + 1.8 * band) * pulse + L(glow_col) * pow(1.0 - facing, 3.0) * 1.4;
}
"""

# The Stained-glass Saint's glass. mode 0: the rose window (UV the point on it, -1..1; UV2.x 1 on its leaded rim):
# a golden heart round a ruby boss, eight petals of ruby, sapphire, emerald and amber with a pale roundel in each, a
# ring of sixteen small panes, every piece leaded, the light shining through (brightest where a sweep of it passes).
# mode 1: a shard of `col` (UV.x 1 at its middle, 0 at its edge, where the lead is).
const GLASS_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 col : source_color = vec4(1.0);
uniform int mode = 0;
varying vec2 pp;
varying float rim;

void vertex() {
	pp = UV;
	rim = UV2.x;
}

vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 jewel(float i) {
	float k = mod(i, 4.0);
	return k < 0.5 ? lin(vec3(0.85, 0.17, 0.28)) : (k < 1.5 ? lin(vec3(0.17, 0.4, 0.88)) : (k < 2.5 ? lin(vec3(0.1, 0.68, 0.39)) : lin(vec3(0.94, 0.55, 0.17))));
}

void fragment() {
	vec3 glass;
	float shine = 1.0;
	float lead;
	if (mode == 0) {
		vec2 p = pp;
		float r = length(p);
		float fw = max(fwidth(p.x) + fwidth(p.y), 1e-4) * 0.7;
		float a = atan(p.y, p.x);
		float lw = 0.045;
		float d = 9.0;
		if (r < 0.3) {
			d = min(abs(r - 0.3), abs(r - 0.12));
			glass = r < 0.12 ? jewel(0.0) * 1.3 : lin(vec3(0.98, 0.78, 0.26));
			shine = 1.35;
		} else if (r < 0.74) {
			float sec = a / 6.28318 * 8.0;
			float si = floor(sec);
			float x = (fract(sec) - 0.5) * 6.28318 / 8.0 * r;
			d = min(abs(r - 0.3), abs(r - 0.74));
			d = min(d, (0.5 - abs(fract(sec) - 0.5)) * 6.28318 / 8.0 * r);
			float oc = length(vec2(x, r - 0.52)) - 0.095;
			d = min(d, abs(oc));
			glass = oc < 0.0 ? lin(vec3(1.0, 0.94, 0.78)) : jewel(si) * mix(1.15, 0.85, smoothstep(0.3, 0.74, r));
		} else if (r < 0.92) {
			float sec = a / 6.28318 * 16.0 + 0.5;
			d = min(abs(r - 0.74), abs(r - 0.92));
			d = min(d, (0.5 - abs(fract(sec) - 0.5)) * 6.28318 / 16.0 * r);
			glass = mod(floor(sec), 2.0) < 0.5 ? lin(vec3(0.98, 0.74, 0.22)) : lin(vec3(0.35, 0.68, 0.95));
		} else {
			d = 0.0;
			glass = vec3(0.0);
		}
		lead = max(1.0 - smoothstep(lw - fw, lw + fw, d), rim);
		// (glass brightest in the middle of each piece, and where the sweep of light is passing)
		shine *= mix(0.7, 1.1, smoothstep(lw, lw + 0.08, d));
		shine *= 0.8 + 0.6 * pow(0.5 + 0.5 * cos(a - TIME * 2.4), 6.0);
	} else {
		float fw = max(fwidth(pp.x), 1e-4);
		lead = 1.0 - smoothstep(0.2 - fw, 0.2 + fw, pp.x);
		glass = col.rgb;
		shine = 0.8 + 0.5 * pp.x;
	}
	ALBEDO = mix(glass * 0.3, vec3(0.03, 0.028, 0.035), lead);
	METALLIC = lead * 0.6;
	ROUGHNESS = mix(0.08, 0.4, lead);
	EMISSION = glass * shine * 3.0 * (1.0 - lead);
}
"""

# The Storm Seraph's lightning arcs (Zap.draw): camera-facing strips, UV.y across, vertex colour alpha how bright;
# a white-hot core in a blue glow, adding light.
const ARC_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.55, 0.78, 1.0, 1.0);

void fragment() {
	float v = UV.y * 2.0 - 1.0;
	float core = exp(-v * v * 30.0);
	float glow = (1.0 - v * v) * (1.0 - v * v) * 0.55;
	ALBEDO = mix(col.rgb * 1.1, vec3(1.0), core * 0.9) * 2.0;
	ALPHA = clamp((core + glow) * COLOR.a, 0.0, 1.0);
}
"""

# The Prismatic Seraph's crystal and orbits. mode 0, the cut stone: white light inside, each facet flashing its own colour
# of the rainbow (picked by the facet's own direction and the angle you see it at, so the colours dance as it tumbles), a
# pale glassy rim. mode 1, an orbit: the rainbow running round the ring (red to violet and back), a glint travelling
# along it. The pair's rainbow; colours as seen, made linear here.
const PRISM_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform int mode = 0;
varying vec3 lp;
varying vec3 ln;

vec3 spec(float t) {
	float h = clamp(t, 0.0, 1.0) * 0.8;
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
vec3 rb(float h) {
	return spec(abs(fract(h) * 2.0 - 1.0));
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (mode == 0) {
		float f = dot(normalize(ln), vec3(0.53, 0.71, 0.46)) * 1.7 + facing * 0.9 + TIME * 0.35;
		vec3 fire = pow(rb(f), vec3(2.2));
		float heart = pow(facing, 4.0);
		ALBEDO = vec3(0.12);
		ROUGHNESS = 0.04;
		SPECULAR = 1.0;
		EMISSION = mix(fire * 1.7, vec3(1.0, 0.97, 1.0) * 2.4, heart * 0.5) + vec3(0.9, 0.95, 1.0) * pow(1.0 - facing, 3.0) * 1.2;
	} else {
		float a = atan(lp.z, lp.x) / 6.2832;
		vec3 c = pow(rb(a - TIME * 0.6), vec3(2.2));
		float gl = pow(0.5 + 0.5 * cos((a - TIME * 0.9) * 6.2832), 24.0);
		ALBEDO = c * 0.2;
		ROUGHNESS = 0.3;
		EMISSION = c * 2.2 + vec3(1.0) * gl * 2.5;
	}
}
"""


# Lightning: jagged forked bolts, drawn as camera-facing strips into an ImmediateMesh. The Storm Seraph's blessing
# makes new ones round itself many times a second (projectile.gd's _process); where it lands, a Zap cracks out
# across the surface and flickers away (it frees itself). Its own random numbers, never the shared ones.
class Zap extends MeshInstance3D:
	const LIFE := 0.3
	var mat: Material
	var normal := Vector3.UP
	var count := 6
	var rng := RandomNumberGenerator.new()
	var _t := 0.0
	var _next := 0.0
	var _bolts := []
	var _bright := 1.0

	func _ready() -> void:
		mesh = ImmediateMesh.new()
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		_next -= delta
		if _next <= 0.0:
			# (it re-forks now and then as it fades, the way a flash of lightning flickers)
			_next = 0.06
			_bright = rng.randf_range(0.6, 1.0)
			_bolts = []
			var x := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
			var y := normal.cross(x)
			for i in count:
				var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / count
				var d := (x * cos(a) + y * sin(a) + normal * rng.randf_range(0.05, 0.4)).normalized()
				_bolts.append([bolt(rng, normal * 0.03, d * rng.randf_range(0.5, 1.1), 9, 0.24, 0.5), 0.04])
			_bolts.append([bolt(rng, normal * 0.03, (normal + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))) * 0.55, 6, 0.3, 0.0), 0.035])
		var cam := get_viewport().get_camera_3d()
		var eye := (cam.global_position - global_position) if cam else normal * 5.0
		var f := 1.0 - _t / LIFE
		draw(mesh, mat, _bolts, eye, _bright * f * f * 1.4)

	# A jagged path from `a` to `b` in `segs` pieces, each kink up to `jag` of the length off the line; with
	# chance `fork` a branch splits off part way along (its points follow the main path's in the same array, after a
	# break: a NAN point).
	static func bolt(r: RandomNumberGenerator, a: Vector3, b: Vector3, segs: int, jag: float, fork: float) -> PackedVector3Array:
		var pts := PackedVector3Array()
		var ln := a.distance_to(b)
		var dir := (b - a) / maxf(ln, 0.0001)
		var u := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := dir.cross(u)
		for i in segs + 1:
			var f := float(i) / segs
			var off := Vector3.ZERO
			if i > 0 and i < segs:
				off = (u * r.randf_range(-1.0, 1.0) + w * r.randf_range(-1.0, 1.0)) * jag * ln * 0.5
			pts.append(a.lerp(b, f) + off)
		if r.randf() < fork and segs >= 3:
			var at := pts[r.randi_range(1, segs - 2)]
			var bd := (dir + (u * r.randf_range(-1.0, 1.0) + w * r.randf_range(-1.0, 1.0)) * 0.9).normalized()
			pts.append(Vector3(NAN, NAN, NAN))
			var sub := bolt(r, at, at + bd * ln * r.randf_range(0.3, 0.5), maxi(2, segs / 2), jag, 0.0)
			pts.append_array(sub)
		return pts

	# Draws `bolts` ([points, width] each, in this node's space) facing `eye` (the camera, in this node's space),
	# `alpha` bright; each strip narrows toward its end.
	static func draw(im: ImmediateMesh, m: Material, bolts: Array, eye: Vector3, alpha: float) -> void:
		im.clear_surfaces()
		if bolts.is_empty() or alpha <= 0.0:
			return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, m)
		var any := false
		for bl in bolts:
			var pts: PackedVector3Array = bl[0]
			var w0: float = bl[1]
			var run := 0
			var runs := pts.size()
			for i in pts.size() - 1:
				var a := pts[i]
				var c := pts[i + 1]
				if is_nan(a.x) or is_nan(c.x):
					run = 0
					continue
				var seg := c - a
				var side := seg.cross(eye - (a + c) * 0.5)
				if side.length() < 1e-6:
					continue
				side = side.normalized()
				var ext := seg.normalized() * w0 * 0.25   # (a little overlap, so the kinks don't gap)
				var wa := w0 * 0.5 * (1.0 - 0.8 * float(run) / runs)
				var wc := w0 * 0.5 * (1.0 - 0.8 * float(run + 1) / runs)
				var al := Color(1, 1, 1, alpha)
				for v in [[a - ext, wa, 0.0], [c + ext, wc, 0.0], [c + ext, wc, 1.0], [a - ext, wa, 0.0], [c + ext, wc, 1.0], [a - ext, wa, 1.0]]:
					var pv: Vector3 = v[0]
					var hw: float = v[1]
					im.surface_set_color(al)
					im.surface_set_uv(Vector2(0.0, v[2]))
					im.surface_add_vertex(pv + side * hw * (1.0 if v[2] < 0.5 else -1.0))
				any = true
				run += 1
		if not any:
			# (a surface needs a vertex: one degenerate triangle)
			for k in 3:
				im.surface_set_color(Color(1, 1, 1, 0))
				im.surface_set_uv(Vector2.ZERO)
				im.surface_add_vertex(Vector3.ZERO)
		im.surface_end()


# The Alchemist's bottle (mode 0): clear glass, the potion in it glowing softly and keeping to the bottom in the world's
# own down whichever way the bottle tumbles, its surface sloshing, a bright line at the surface, bubbles rising, a tall
# glint down one side. Mode 1: a shard of the broken glass (drawn two-sided). `liq` arrives linear (source_color).
const POTION_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
uniform vec4 liq : source_color = vec4(1.0);
uniform int mode = 0;
varying vec3 rel;   // from its middle, in the world's directions
varying vec3 lp;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void vertex() {
	lp = VERTEX;
	rel = mat3(MODEL_MATRIX) * VERTEX;
}
void fragment() {
	vec3 pc = liq.rgb;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 3.0);
	float streak = exp(-pow(abs((NORMAL.x + 0.45) * 7.0), 2.0)) * smoothstep(-0.6, 0.2, NORMAL.y);
	vec3 glass = L(vec3(0.86, 0.92, 0.97));
	vec3 c;
	vec3 em;
	float a;
	if (mode == 0) {
		float sc = max(length(MODEL_MATRIX[1].xyz), 1e-5);
		vec3 rw = rel / sc;
		float lv = -0.004 + 0.007 * sin(TIME * 9.0 + rw.x * 70.0) + 0.005 * sin(TIME * 13.0 + rw.z * 90.0);
		float inl = 1.0 - smoothstep(lv - 0.0025, lv + 0.0025, rw.y);
		float men = exp(-pow(abs((rw.y - lv) / 0.004), 2.0));
		float bub = 0.0;
		float ang = atan(lp.z, lp.x);
		float rr = length(lp.xz);
		for (int k = 0; k < 6; k++) {
			float fk = float(k);
			float th = fk * 2.39996 - 3.14159;
			float yb = -0.08 + fract(TIME * (0.5 + 0.13 * fk) + fk * 0.37) * 0.1;
			float da = abs(mod(ang - th + 3.14159, 6.28318) - 3.14159) * rr;
			float d = length(vec2(da, lp.y - yb)) - (0.0035 + 0.0015 * fract(fk * 0.618));
			bub = max(bub, exp(-pow(abs(d / 0.0012), 2.0)) + 0.35 * step(d, 0.0));
		}
		vec3 lc = pc * (0.5 + 0.5 * facing);
		lc = mix(lc, mix(pc, vec3(1.0), 0.6), clamp(bub, 0.0, 1.0));
		c = mix(glass * 0.18 + pc * 0.05, lc, inl);
		c = mix(c, mix(pc, vec3(1.0), 0.5), men * 0.8);
		em = pc * (0.85 * inl + 0.6 * men + 0.5 * bub * inl) + pc * 0.06;
		a = mix(0.2 + 0.65 * fres, 0.9, inl);
	} else {
		c = glass * 0.5 + pc * 0.25;
		em = pc * 0.25;
		a = 0.5 + 0.45 * fres;
	}
	c = mix(c, vec3(1.0), streak * 0.7);
	em += vec3(0.9) * streak * 0.5;
	ALBEDO = c;
	EMISSION = em;
	ALPHA = clamp(max(a, streak * 0.85), 0.0, 1.0);
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	RIM = 0.3;
	RIM_TINT = 0.4;
}
"""


# DJ Sqrltail_'s acorn (_acorn_mat): mode 0 the nut (glossy chestnut, darker to the point, faint streaks along it, a
# pale scar on top), 1 the cap (overlapping scales in rows, dark between them, a stalk, a smoother pale underside),
# 2 a split half (outside the nut, inside the pale kernel), 3 a crumb of kernel. Colours as seen, made linear once.
const ACORN_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform int mode = 0;
uniform float k = 1.25;
varying vec3 lp;
varying vec3 ln;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float hh(vec2 c) {
	uvec2 u = uvec2(ivec2(c) + ivec2(65536));
	uint h = (u.x * 1597334677u) ^ (u.y * 3812015801u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 65535u) / 65535.0;
}
void vertex() {
	lp = VERTEX / k;
	ln = NORMAL;
}
void fragment() {
	float ang = atan(lp.z, lp.x);
	float y = lp.y;
	vec3 c;
	float rough = 0.24;
	float spec = 0.65;
	bool inner = (mode == 2 && !FRONT_FACING) || mode == 3;
	if (inner) {
		float g = hh(floor(lp.xy * 900.0) + floor(lp.z * 900.0));
		c = mix(vec3(0.86, 0.76, 0.52), vec3(0.95, 0.88, 0.66), g * 0.6 + 0.2);
		rough = 0.85;
		spec = 0.3;   // (a back face's NORMAL already arrives turned round: cull_disabled)
	} else if (mode == 1) {
		if (y > 0.0445 && length(lp.xz) < 0.0075) {
			c = vec3(0.4, 0.29, 0.16) * (0.85 + 0.15 * sin(ang * 5.0));
			rough = 0.85;
		} else if (ln.y < -0.4) {
			c = vec3(0.62, 0.5, 0.31);
			rough = 0.6;
		} else {
			// shingled scales: each a rounded tongue pointing to the rim, pale at its tip, shaded where the row above
			// laps over it
			vec2 g = vec2(ang / 6.2832 * 24.0, (0.047 - y) / 0.005);
			float row = floor(g.y);
			g.x += 0.5 * mod(row, 2.0);
			vec2 cell = floor(g);
			vec2 f = fract(g) - vec2(0.5, 0.2);
			float d = length(vec2(f.x * 1.05, max(f.y, 0.0) * 1.3));
			float sc = 1.0 - smoothstep(0.42, 0.56, d);
			float tone = hh(cell + vec2(row * 7.0, 3.0));
			float lap = smoothstep(-0.2, 0.25, f.y);
			vec3 sk = mix(vec3(0.42, 0.32, 0.19), vec3(0.74, 0.62, 0.42), lap) * (0.85 + 0.3 * tone);
			c = mix(vec3(0.3, 0.21, 0.12), sk, sc);
			rough = 0.78;
			spec = 0.4;
		}
	} else {
		float st = 0.5 + 0.5 * sin(ang * 11.0 + sin(y * 120.0 + ang * 3.0) * 0.6);
		c = mix(vec3(0.32, 0.18, 0.07), vec3(0.6, 0.36, 0.15), smoothstep(-0.066, -0.03, y));
		c *= 0.86 + 0.14 * st;
		c = mix(c, vec3(0.6, 0.48, 0.22), smoothstep(-0.002, 0.016, y) * 0.45);
		c = mix(c, vec3(0.2, 0.12, 0.06), 1.0 - smoothstep(-0.0665, -0.062, y));
		c = mix(c, vec3(0.78, 0.66, 0.44), smoothstep(0.0195, 0.021, y));
	}
	ALBEDO = L(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = 0.15;
	RIM_TINT = 0.5;
}
"""
