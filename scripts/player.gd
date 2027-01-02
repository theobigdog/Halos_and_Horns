# The local player. Plays as either an angel (throws blessings) or a demon
# (possesses props). T toggles first/third person; each side remembers its view.
extends CharacterBody3D

signal scared          # a demon's Fear caught us
signal hit_confirmed   # one of our throws hit a demon
signal threw(kind)     # we threw a blessed projectile of this kind
signal form_changed    # we possessed a prop or returned to demon form
signal taunted(taunt_name)
signal launched(origin, velocity, kind, gravity, seq)   # a throw left our hand (multiplayer forwards it)
signal hit_taken(damage, by)              # a counted hit on us as a demon (host decides); by = who
signal skill_used(skill_id, origin, dir, point, index)   # main decides what actually happens
signal melee_used(origin, dir)
signal leapt                              # an angel with Leap of Faith jumped
signal vanish_over                        # our Invisibility has just run out (not: it was taken from us)
signal released_possessed                 # we left a real (possessed) prop behind
signal bumped(thing, impulse)             # we ran into a loose prop, or a disguised demon: shove it (host decides)
signal no_room                            # tried to change into something that doesn't fit here
signal no_landing                         # aimed a Teleport where there is no room for us as we are
signal guised(on)                         # Skin Swap: we look like an angel, or no longer
signal no_minion_room                     # ...or a Minion where there is none for what it looks like
signal cant_possess                       # that placed prop is marked "can't be possessed" (copying it is fine)
signal cant_copy                          # that placed prop is marked "can't be copied" (Sara, Dec 13: no changing into it)
signal animate_pressed(n)                 # E: our disguise does its thing (the n-th press since we became it)
signal door_pressed(at)                   # E on a door, online: main passes it to the host (at = the door's key)

const GameRules = preload("res://scripts/game_rules.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Facts = preload("res://scripts/menu_facts.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
static var PlainFirst: GDScript:
	get:
		if PlainFirst == null:
			PlainFirst = load("res://scripts/plain_first.gd")
		return PlainFirst
static var Projectile: GDScript:
	get:
		if Projectile == null:
			Projectile = load("res://scripts/projectile.gd")
		return Projectile
const ThrowStart = preload("res://scripts/throw_start.gd")
const Brush = preload("res://scripts/brush.gd")   # (landscaping you push through: Dec 20)
const PropRiding = preload("res://scripts/prop_riding.gd")
const CloudStep = preload("res://scripts/cloud_step.gd")   # (who stands on a cloud, whom a vent throws)
static var SlowGround: GDScript:   # (lava slows angels, holy water demons)
	get:
		if SlowGround == null:
			SlowGround = load("res://scripts/slow_ground.gd")
		return SlowGround
static var DeepWater: GDScript:   # (water you wade in: Dec 24)
	get:
		if DeepWater == null:
			DeepWater = load("res://scripts/water_deep.gd")
		return DeepWater
static var Shoved: GDScript:   # (shoved as a prop: we go as the real one would, Dec 22)
	get:
		if Shoved == null:
			Shoved = load("res://scripts/shoved.gd")
		return Shoved
static var Tipping: GDScript:   # (a disguise goes over, and falls off what doesn't hold it up: Dec 25)
	get:
		if Tipping == null:
			Tipping = load("res://scripts/tipping.gd")
		return Tipping
const Effects = preload("res://scripts/effects.gd")
static var FxWarmup: GDScript:
	get:
		if FxWarmup == null:
			FxWarmup = load("res://scripts/fx_warmup.gd")
		return FxWarmup
const Blessings = preload("res://scripts/blessings.gd")
static var Taunts: GDScript:
	get:
		if Taunts == null:
			Taunts = load("res://scripts/taunts.gd")
		return Taunts
const Sfx = preload("res://scripts/sfx.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Skills = preload("res://scripts/skills.gd")
const TeamLean = preload("res://scripts/team_lean.gd")   # (team ahead: the team behind's helps, Dec 13)
static var DoorLeaf: GDScript:
	get:
		if DoorLeaf == null:
			DoorLeaf = load("res://scripts/door_leaf.gd")
		return DoorLeaf
const LookAlikes = preload("res://scripts/look_alikes.gd")
static var SwingGate: GDScript:
	get:
		if SwingGate == null:
			SwingGate = load("res://scripts/swing_gate.gd")
		return SwingGate
const Unstick = preload("res://scripts/unstick.gd")
const TeleportSpot = preload("res://scripts/teleport_spot.gd")
const OwnFade = preload("res://scripts/own_fade.gd")   # (our own disguise, when it fills our view)
const Bounce = preload("res://scripts/bounce.gd")       # (Dec 29: ...and bouncing as that kind of ball does)
static var HoopPlay: GDScript:   # (Dec 22: disguised as a ball, through a basketball hoop)
	get:
		if HoopPlay == null:
			HoopPlay = load("res://scripts/hoop_play.gd")
		return HoopPlay
static var Rides: GDScript:   # (riding the carousel: Dec 15, _ride_along)
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides
static var Vortex: GDScript:   # (dragged in by a Vacuum Orb: _drag)
	get:
		if Vortex == null:
			Vortex = load("res://scripts/vortex.gd")
		return Vortex
const HoverFlap = preload("res://scripts/hover_flap.gd")

const ANGEL_SPEED := 6.0
const DEMON_SPEED := 6.5
const MOUSE_SENSITIVITY := 0.0025   # (times mouse_speed)
static var mouse_speed := 1.0        # Settings: 1 = as it always was (Creative goes by it too)
static var invert_look := false      # Settings: up is down
const PROJECTILE_SPEED := 80.0
const PROJECTILE_GRAVITY := 4.0
const WEAK_THROW_BELOW := 0.25    # under 25% blessing stamina, throws get slower and droop more
const POSSESS_REACH := 6.0        # how far past the camera a demon can possess
const THIRD_PERSON_DISTANCE := 3.5

const BODY_HEIGHT := Bodies.BODY_HEIGHT
const CAMERA_ABOVE_HEAD := 0.45   # third person: centered behind you, crosshair just above your head
const OUTLINE_COLOR := Color(1.0, 0.35, 0.1)
const RUN_MULTIPLIER := 1.6       # Shift
const SNEAK_MULTIPLIER := 0.45    # Ctrl

# Throwing: click as fast as you like until blessing stamina runs out; holding the button only throws slowly
# (Ted, Nov 18: "too easy to kill a demon once you get your hands on them"). Quick Blessings turns the hold
# into a machine gun. All first guesses.
const THROW_COOLDOWN := 0.1       # clicking: up to 10 throws per second
const HOLD_THROW_EVERY := 0.6     # holding the button down: one throw this often...
const QUICK_HOLD_THROW_EVERY := 0.1   # ...or a machine gun with Quick Blessings
const THROW_STAMINA_MAX := 100.0
const THROW_COST := 10.0          # 10 throws from full (was 7, then 12; Nov 26: "runs out a little too quickly")
const THROW_REGEN := 18.0         # per second, ~1.5 throws a second once empty (was 30; Quick Blessings: x6)
const THROW_REGEN_DELAY := 0.0    # pause after a throw before regen starts (0 = always regenerating)

# Sprinting: its own stamina pool, separate from throwing.
const SPRINT_MAX := 100.0
const SPRINT_DRAIN := 22.0        # per second while running (~4.5 s from full)
const SPRINT_REGEN := 18.0
const SPRINT_REGEN_DELAY := 0.8
const SPRINT_RESTART := 25.0      # once empty, need this much back before running again

# Demons' Hatred: their "mana". Fills slowly; flying and demon skills spend it.
const HATRED_MAX := 100.0
const HATRED_REGEN := 4.0
const HATRED_FLY_DRAIN := 22.0    # while flying; minus regen = ~5.5 s of flight from full

# Flying (a demon skill, any form): hold its key for upward thrust, let go to fall.
# Thrust beats gravity, so you keep speeding up toward FLY_MAX_RISE. Jumping first
# gives a head start; from standing it takes a moment to build speed.
const FLY_THRUST := 24.0          # m/s² upward (gravity pulls ~13.2 the other way)
const FLY_MAX_RISE := 11.0
const FLY_CATCH_BOOST := 2.6      # thrust multiplier while still falling (stops a fall in a fraction of a second)        # top climbing speed, m/s
const PULL_SPEED := 24.0          # being yanked by a vacuum orb (much faster than the props)

const TAUNT_COOLDOWN := 0.8

# Movement feel, the same for everybody.
var tuning := {
	"ground_accel": 45.0,    # m/s² to reach full speed (higher = snappier starts)
	"ground_decel": 35.0,    # m/s² to stop (lower = more slide)
	"air_accel": 12.0,       # steering in the air
	"gravity_scale": 1.35,   # >1 = less floaty
	"fall_multiplier": 1.5,  # extra gravity on the way down
	"jump_velocity": 5.6,
	"head_bob": 1.0,         # 0 = off
	"camera_kick": 1.0,      # FOV widening when you run/dash, a lean when you strafe, landing squash (0 = off)
	"coyote_time": 0.1,      # seconds after running off a ledge you can still jump
	"jump_buffer": 0.12,     # press jump this early before landing and it still counts
	# Flying Dash (see _dash_step and _update_dash_momentum)
	"dash_speed": 22.0,        # m/s during the burst (Ted, Nov 28: "a little weak": it was 18 for 0.25 s, 4.5 m)
	"dash_time": 0.4,          # seconds the burst lasts (speed x time = distance: 8.8 m)
	"dash_carry": 0.75,        # share of the burst speed you keep as momentum afterwards
	"dash_ground_drag": 9.0,   # m/s of momentum lost per second on the ground
	"dash_air_drag": 2.0,      # ...and in the air
	"dash_turn_loss": 0.15,    # share of the momentum a slow, wide 180 costs
	"dash_sharp_turn": 360.0,  # turning this fast (deg/s) or faster costs the most: a 180 kills it all
}

var role := "demon"           # "angel" or "demon"
var frozen := false           # true while angels wait out the hiding period
var held := false             # another map is being made and there is no ground: nothing moves us, no gravity either (main.load_map, main._onto_new_map)
var possessed_type := ""      # prop type the demon currently looks like ("" = demon form)
var possessed_index := -1     # >= 0 when that's a real map prop we possessed (not a copy)
var look_target_type := ""    # prop type the demon is aiming at (for the HUD hint)
var first_person := {"angel": true, "demon": false}
var hold_fraction := 0.0      # 0-1 progress of hold-to-return (for the HUD)
var blessing := "holy_light"  # which blessed projectile an angel throws
var running := false
var sneaking := false
var throw_stamina := THROW_STAMINA_MAX
var throw_regen_multiplier := 1.0   # the future "quick regen" power-up raises this
var exhausted := 0.0          # seconds left of the Hatred Neutralizer's cost: no blessing stamina, no throwing (Dec 14)
var sprint_stamina := SPRINT_MAX
var hatred := 0.0
var hatred_regen_multiplier := 1.0  # a future power-up raises this; high enough = endless flight
var flying := false
var skill_lock := 0.0         # seconds left of a vacuum lockout (no skills, no flying)
var loadout := Skills.DEFAULTS.duplicate(true)
var skill_cd := {}            # skill id -> seconds until ready
var melee_cd := 0.0
var last_taunt := ""
var input_enabled := true      # false while a menu is open
var net_mode := ""            # "" offline/practice, "server" = host, "client" = joined someone
var test_input := {}          # automated tests only: {"dir": Vector2, "sneak", "run", "jump": bool}

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _throw_cooldown := 0.0
var _since_throw := 99.0         # seconds since our last throw (holding the button throws slowly)
var _throw_strength := 1.0
var _throw_regen_wait := 0.0
var _sprint_regen_wait := 0.0
var _sprint_exhausted := false
var _taunt_cooldown := 0.0
var _holding := false
var _hold_time := 0.0
var _form_height := BODY_HEIGHT
var _hover_prop: Node3D       # prop currently outlined under the crosshair
var _outline_mat: StandardMaterial3D
var _bob_phase := 0.0
var _bob_offset := 0.0
var _land_dip := 0.0
var _was_on_floor := true
var _fall_speed := 0.0
var _dash_time := 0.0          # seconds left of the dash burst
var _dash_dir := Vector3.ZERO  # where the burst is going (any direction, up and down too)
var _dash_grab := 0.0          # seconds left in which a dash into a wall grabs its top edge from further down
const DASH_GRAB_TIME := 1.1
const DASH_LEDGE_REACH := 2.2  # ...this far above your head (an ordinary grab: LEDGE_REACH)
# (the dash's own flying punch, scripts/dash_punch.gd, which every body has; the rest only if one ever lacks it.
# main.gd's fx "act" asks everyone else's copy of the dasher for the first of these: character_rig times it.)
const DASH_ANIMS := ["Dash_Punch", "Unarmed_Melee_Attack_Punch_A", "Unarmed_Melee_Attack_Punch_B", "1H_Melee_Attack_Stab", "Throw"]
var _momentum := Vector2.ZERO  # sideways speed left over from a dash, on top of walking
var _momentum_ref := 0.0       # how much momentum the dash gave us (turn costs are a share of this)
var _steer_local := Vector2.ZERO   # last direction steered, relative to where we face
var _shove_left := false       # ...or it's what's left of a shove (_carry_on)
var _pull_target := Vector3.ZERO
var _pull_time := 0.0
var minion: Node3D = null     # our decoy, if we have one out (main creates it)
var vanish_time := 0.0         # Invisibility: seconds left
var pick_minion_form: Callable # main: a random prop type that's on the map right now
var teleport_dest: Callable    # main: where a Teleport from here to there puts us (INF: nowhere)
var minion_spot: Callable      # main: where a Minion sent there stands (INF: nowhere)
var _asked := [0.0, -INF]      # which way we faced when we last asked for one, and when (s)
var scalded := 0.0            # seconds left of Liquid Fire's slow Blessing (Dec 18; main / the host tells us: scald())
var blinded := 0.0            # seconds left of Blinding Powder: the white, then...
var blind_fade := 1.0         # ...this many at the end for the world to come back
var burning := 0.0            # seconds left standing in demon fire (main refreshes it)
var feared := 0.0             # seconds left panicking from a demon's Fear
var _fear_from := Vector3.ZERO
var _fear_dir := Vector3.ZERO
var _fear_turn := 0.0
var _move_dir := Vector2.ZERO # last movement keys held (Holy Leap launches that way)
var _leaping := false         # in the air from a Holy Leap jump (strong steering; the camera widens a little)
var _stomping := false
var _leap_peak := 0.0          # the highest we got since leaving the ground (a stomp from higher hurts more)
var _fear_phase := Vector2.ZERO
# Camera juice (only on your own screen; nothing here changes how you actually move)
const BASE_FOV := 75.0
var _coyote := 0.0             # seconds left to still jump after leaving the ground
var _jump_buffer := 0.0        # seconds left on an early jump press
var _shake := 0.0              # camera shake strength, dies away
var _roll := 0.0               # strafing lean
var _squash := 0.0             # landing squash of your own body / prop (third person)
var _cam_y := 0.0              # our height at the last step (for the camera's lag)
var _cam_lag := 0.0            # how far the third-person camera trails a step or a bump, m

var shape_node: CollisionShape3D
var _smooth: Node3D             # holds the body and camera as DRAWN: between physics steps (see _process)
var visual_root: Node3D
var _flames: CPUParticles3D
var pivot: Node3D
var spring: SpringArm3D
var camera: Camera3D
var voice: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("snow_walker")   # (leaves footprints in snow: snow_tracks.gd)
	floor_max_angle = deg_to_rad(Facts.STANDS)   # (stairs' smooth ramps are about 45 degrees)
	# Never get carried or launched by something moving under or next to us (other
	# players' bodies jump around as positions arrive). There are no moving platforms.
	platform_floor_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	collision_mask = 1 | 2   # the world, plus the invisible map walls and ceiling
	shape_node = CollisionShape3D.new()
	add_child(shape_node)
	_smooth = Node3D.new()
	_smooth.name = "Smooth"
	add_child(_smooth)
	visual_root = Node3D.new()
	_smooth.add_child(visual_root)
	_flames = Effects.fly_flames()   # flying: flames from under you (you see them in third person)
	_smooth.add_child(_flames)
	_flames.position.y = 0.1
	Effects.flame_body(_flames, func() -> Array: return [visual_root if possessed_type == "" else _prop_visual(), possessed_type])
	pivot = Node3D.new()
	_smooth.add_child(pivot)
	spring = SpringArm3D.new()
	spring.margin = 0.2
	spring.collision_mask = 0   # (it only holds the camera: _update_boom keeps it out of things)
	spring.add_excluded_object(get_rid())
	pivot.add_child(spring)
	camera = Camera3D.new()
	spring.add_child(camera)
	camera.current = true
	_warm_ghost()
	voice = AudioStreamPlayer3D.new()
	voice.bus = Sfx.BUS
	voice.unit_size = 6.0
	voice.max_distance = 70.0
	voice.position.y = 1.0
	add_child(voice)
	set_role(role)


func set_role(new_role: String) -> void:
	_forget_shove()
	end_linger(false)
	role = new_role
	collision_mask = (collision_mask & ~CloudStep.LAYER) | CloudStep.feels(role)
	_out_of_cloud = CLOUD_LOOKS if role == "angel" else 0
	possessed_type = ""
	look_target_type = ""
	_holding = false
	hold_fraction = 0.0
	_set_hover(null)
	pivot.rotation = Vector3.ZERO
	throw_stamina = THROW_STAMINA_MAX
	exhausted = 0.0
	sprint_stamina = SPRINT_MAX
	_sprint_exhausted = false
	hatred = HATRED_MAX           # demons start full, so they can fly to a hiding spot
	last_taunt = ""
	possessed_index = -1
	flying = false
	skill_lock = 0.0
	skill_cd.clear()
	stunned = 0.0
	hover_left = 0.0
	hound_left = 0.0
	guise_left = 0.0
	guise = {}
	_struck_down = false
	melee_cd = 0.0
	clear_dash()
	_pull_time = 0.0
	_drag_left = 0.0
	burning = 0.0
	scalded = 0.0
	blinded = 0.0
	feared = 0.0
	vanish_time = 0.0
	powerups.clear()
	sense_alarm = false
	_mantle_time = 0.0
	_let_go()
	_leaping = false
	_stomping = false
	_apply_form()


# Whoever becomes an angel where a cloud step is (they fell through it a moment ago) is lifted out on top, not shoved out below.
const CLOUD_LOOKS := 30     # steps after that in which we look
var _out_of_cloud := 0

func _up_through_a_cloud() -> void:
	_out_of_cloud -= 1
	var top: float = CloudStep.top_of(get_world_3d().direct_space_state, global_position, _form_height)
	if top > -INF and top < global_position.y + _form_height:
		global_position.y = top + 0.02
		velocity.y = maxf(velocity.y, 0.0)


# The wardrobe's last slot: an angel's blessing type, a demon's flame colour.
# (Ted, Dec 8: no key changes the blessing any more. Whatever an angel starts the round with, they keep, unless the
# shrine puts them in a saved outfit with another.)
func _apply_trail() -> void:
	var o: Dictionary = outfits.get(role, {})
	if role == "angel" and o.get("trail", "") in Blessings.names():
		blessing = o["trail"]
	elif guise_left > 0.0:
		blessing = guise["trail"] if str(guise.get("trail", "")) in Blessings.names() else "holy_light"   # (theirs)
	elif role == "angel":
		blessing = "holy_light"   # (a trail with no blessing of its own here yet: the first one)
	elif role == "demon" and _flames:
		Effects.tint_flames(_flames, Characters.trail_color("demon", o))


# A new look on the body we're in (the shrine, or the Wardrobe mid-round): the body and what goes with it, nothing else.
# Crouched stays crouched, and the view stays as it is, hidden body and all.
func wear_look() -> void:
	if possessed_type != "":
		return   # (a prop: we wear it when we come out)
	for child in visual_root.get_children():
		child.queue_free()
	_ghost_on = false   # (still invisible? the next frame makes it ghostly again)
	_put_on_body()


func _put_on_body() -> void:
	var body := Bodies.make(body_role(), guise if guise_left > 0.0 else outfits.get(role, {}))
	_apply_trail()
	visual_root.add_child(body)
	_rig = body if body.has_method("play_action") else null


func _apply_form() -> void:
	_forget_shove()
	_forget_stone()
	hanging = false
	_rig = null
	_tumble = Basis()
	_tip_left = 0.0
	_pose_lift = 0.0
	if _tips != null:
		_tips.forget()
	_fit = Basis()
	_fit_on = false
	_fit_turn = 0.0
	_fit_shift = Vector3.ZERO
	_stuck = 0.0
	shape_node.basis = Basis()
	_slim_by = 0.0
	crouched = false
	anim_presses = PropLib.state_of(possessed_type)   # (a prop placed lit / open: E goes on from there)
	fuse_lit = false
	_rocket_left = 0.0
	_rocket_burn = 0.0
	rocket_serial += 1   # (a new form: whatever rocket was in the air is called off)
	if _cam_glide and _cam_glide.is_running():
		_cam_glide.kill()   # (it was on its way to the last form's height; how high it goes now: _apply_camera)
		pivot.position = Vector3.ZERO
	for child in visual_root.get_children():
		child.queue_free()
	_ghost_on = false   # a new look: (still invisible?) the next frame makes it ghostly again
	visual_root.rotation.y = 0.0
	if possessed_type != "":
		var look := PropLib.make_visual(possessed_type)
		visual_root.add_child(look)
		_prop_built = look.transform
		_prop_pose_now = Transform3D.IDENTITY
		shape_node.shape = PropLib.make_shape(possessed_type)
		_form_height = PropLib.height(possessed_type)
	else:
		_put_on_body()
		shape_node.shape = Bodies.make_shape(body_role())
		_form_height = Bodies.height_for(body_role())
	shape_node.position.y = _form_height / 2.0
	_apply_camera()


func _apply_camera() -> void:
	_pivot_low = 0.0
	if first_person[role]:
		# Eyes at the top of the body, or just above the possessed prop.
		pivot.position.y = _form_height * 0.9 if possessed_type == "" else _form_height + 0.15
		_pivot_base = pivot.position.y
		spring.position.x = 0.0
		_set_boom(0.0)
		visual_root.visible = false
	else:
		# Straight behind you (centered), with the crosshair a little above your head,
		# so your own body sits just under it instead of covering it.
		pivot.position.y = maxf(_form_height, 0.6) + CAMERA_ABOVE_HEAD
		_pivot_base = pivot.position.y
		spring.position.x = 0.0
		_set_boom(THIRD_PERSON_DISTANCE)
		visual_root.visible = true
		if is_inside_tree():   # (under a low roof from the first frame on, not from the next step)
			_pivot_low = _roof_low()
			pivot.position.y -= _pivot_low


# The third-person camera keeps out of walls and hills by itself (Ted, Dec 3: "weird flicker"). The SpringArm
# used to do it, snapping the camera to whatever its ray hit each physics frame: looking down a slope with the
# land rising behind you, the ray skimmed the bent ground and hit it near you one frame, missed it the next, so
# the camera jumped in and out every frame. Now a small ball is swept back from the pivot, the camera comes in
# quickly when something's there and goes back out gently (at most BOOM_OUT m/s), so a near miss can't flicker.
const BOOM_OUT := 5.0       # m/s back out (a first guess)
const BOOM_IN := 20.0       # how quickly it pulls in (per second, as a share of the gap)
const BOOM_BALL := 0.2      # the ball's radius (the spring's old margin)
const CAM_OFF := 0.12       # m it stays off whatever is straight behind us
var cam_back := THIRD_PERSON_DISTANCE   # how far back the camera wants to be
var own_fade := OwnFade.new()
var _boom_ball: SphereShape3D
var _seen_through: Array[RID] = []   # window leaves between us and the camera (the crosshair looks through them too)


func _set_boom(length: float) -> void:
	cam_back = length
	spring.spring_length = length


# A floor or ceiling close over our head: the point the camera hangs from (0.45 m above it) comes down under it. It
# used to end up on the storey above, and the whole view with it (Ted, Dec 20: standing on crates in the Tavern he saw
# the room upstairs). Only that, so the view changes as little as it can (he hates a view that swings about near walls),
# and only for something as wide as a floor: a prop hiding under a table or a cart keeps its view from above it.
const ROOF_GAP := 0.26       # m the camera's point stays under it (more than BOOM_BALL, or the ball starts stuck)
const ROOF_WIDE := 1.3       # m: it goes on this far, or to a wall, to at least three sides, or to two that meet in a corner...
const STAIR_FEEL := 0.35     # m: ...or it comes down to one side and goes up to the other: we're under some stairs
const STAIR_RISE := 0.1
const ROOF_BACK := 1.5       # m/s back up again
var _pivot_low := 0.0        # how far the point is down now
var _over_room := INF        # m it may still go up, trailing a step (_cam_lag)


func _roof_low() -> float:
	if first_person[role] or pivot.top_level:
		return 0.0
	var space := get_world_3d().direct_space_state
	var want := _pivot_base + _step_lift
	var from := global_position + Vector3.UP * minf(_form_height * 0.5, want * 0.5)
	var q := PhysicsRayQueryParameters3D.create(from, global_position + Vector3.UP * (want + ROOF_GAP + 0.5), 1, _not_us())
	var hit := space.intersect_ray(q)
	_over_room = INF
	if hit.is_empty() or _is_thing(hit["collider"]):
		return 0.0
	var roof: float = hit["position"].y
	if _wide_roof(space, q, roof):
		_over_room = roof - global_position.y - minf(want, roof - global_position.y - ROOF_GAP) - ROOF_GAP
		return clampf(want + ROOF_GAP - (roof - global_position.y), 0.0, want - _form_height * 0.5)
	return 0.0


# (Dec 25: close to a wall it only went on to two or three sides, and the view was above the ceiling again, and nothing could
# be picked from up there. Now a wall it reaches counts as well as more roof.)
func _wide_roof(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, roof: float) -> bool:
	var under := Vector3(global_position.x, roof - 0.1, global_position.z)
	var closed := []    # to each side in turn: does it go on, or end at a wall?
	var goes_on := []
	var high := []
	for d: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
		q.from = under
		q.to = under + d * ROOF_WIDE
		var wall := space.intersect_ray(q)
		if not wall.is_empty() and _is_thing(wall["collider"]):
			wall = {}
		q.from = under + d * (ROOF_WIDE if wall.is_empty() else maxf(under.distance_to(wall["position"]) - 0.05, 0.0))
		q.to = q.from + Vector3.UP * 0.5
		var on := not space.intersect_ray(q).is_empty()
		goes_on.append(on and wall.is_empty())
		closed.append(on)
		q.from = under + d * STAIR_FEEL + Vector3.DOWN * 0.5
		q.to = q.from + Vector3.UP * 1.5
		var over := space.intersect_ray(q)
		high.append(over["position"].y if not over.is_empty() else roof + 1.0)
	if closed.count(true) >= 3:
		return true
	for i in 4:
		var j := (i + 1) % 4
		if closed[i] and closed[j] and (goes_on[i] or goes_on[j]):
			return true
		if high[i] < roof - STAIR_RISE and high[(i + 2) % 4] > roof + STAIR_RISE:
			return true
	return false


# A prop or somebody, not a piece of the map.
func _is_thing(c: Object) -> bool:
	return c is CharacterBody3D or c is AnimatableBody3D or (c is Node and (c as Node).is_in_group("prop"))


func _update_boom(delta: float) -> void:
	_seen_through.clear()
	if is_inside_tree():
		var low := _roof_low()
		if low > 0.0 or _pivot_low > 0.0:
			_pivot_low = low if low > _pivot_low else move_toward(_pivot_low, low, delta * ROOF_BACK)
			if not pivot.top_level and not (_cam_glide and _cam_glide.is_running()):   # (that is on its way there)
				pivot.position.y = _pivot_base + _step_lift - _pivot_low
	if cam_back <= 0.0 or not is_inside_tree():
		spring.spring_length = cam_back
		return
	if _boom_ball == null:
		_boom_ball = SphereShape3D.new()
		_boom_ball.radius = BOOM_BALL
	var from := spring.global_position
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _boom_ball
	q.transform = Transform3D(Basis(), from)
	q.motion = spring.global_transform.basis.z.normalized() * cam_back
	q.collision_mask = 1
	if brushing < Brush.THICK:   # (out of a big bush, as ever; not when we're pushing through one)
		q.collision_mask |= Brush.THICK_LAYER
		q.collide_with_areas = true
	q.exclude = _not_us()
	var space := get_world_3d().direct_space_state
	var r := space.cast_motion(q)
	# (through a window's open leaves: walking along a wall under one, the view shot in to our head and out again at every
	# leaf, Dec 24. They are a body of their own with the meta "see_through": hollow_buildings.gd)
	for go in 3:
		if r.size() < 2 or r[1] >= 1.0:
			break
		var way := q.motion
		q.motion = Vector3.ZERO
		q.transform.origin = from + way * r[1]
		for h in space.intersect_shape(q, 8):
			if (h["collider"] as Object).has_meta("see_through"):
				_seen_through.append(h["rid"])
		q.motion = way
		q.transform.origin = from
		if _seen_through.is_empty() or _seen_through[-1] in q.exclude:
			break
		q.exclude = _not_us() + _seen_through
		r = space.cast_motion(q)
	var target := cam_back * (r[0] if r.size() > 0 else 1.0)
	# (a sweep takes no notice of what it already touches where it starts: a thin prop flush against a wall saw the world from
	# behind that wall. So a line as well, and it never eases: nobody looks from behind a wall, not for a frame. Dec 25)
	var line := PhysicsRayQueryParameters3D.create(from, from + q.motion * (1.0 + CAM_OFF / cam_back), 1, q.exclude)
	var hard := INF
	for go in 4:
		var hit := space.intersect_ray(line)
		if hit.is_empty():
			break
		if (hit["collider"] as Object).has_meta("see_through"):
			_seen_through.append(hit["rid"])
			line.exclude = line.exclude + [hit["rid"]]
			continue
		var at := maxf(from.distance_to(hit["position"]) - CAM_OFF / maxf(absf(q.motion.normalized().dot(hit["normal"])), 0.3), 0.0)
		target = minf(target, at)
		if not _is_thing(hit["collider"]):
			hard = at
		break
	if target > 0.0:
		q.motion = Vector3.ZERO
		if not space.intersect_shape(q, 1).is_empty():   # (touching something already: a much smaller ball too)
			_boom_ball.radius = CAM_OFF * 0.6
			q.motion = line.to - line.from
			r = space.cast_motion(q)
			target = minf(target, q.motion.length() * (r[0] if r.size() > 0 else 1.0))
			_boom_ball.radius = BOOM_BALL
	var now := minf(spring.spring_length, hard)
	if target < now:
		now = lerpf(now, target, minf(delta * BOOM_IN, 1.0))
	else:
		now = move_toward(now, target, delta * BOOM_OUT)
	spring.spring_length = now


# How far up and down you can look. (Ted, Nov 28: "we need to be able to look directly straight up. Sometimes
# demons are assholes and fly right above you and there is nothing you can do." Up stopped at 69 degrees.)
const LOOK_DOWN := -1.45
const LOOK_UP := 1.55


# A mouse movement as this player likes it (Settings: how fast, and which way is up).
static func steered(mouse_move: Vector2) -> Vector2:
	return mouse_move * Vector2(mouse_speed, -mouse_speed if invert_look else mouse_speed)


func look(mouse_move: Vector2) -> void:
	mouse_move = steered(mouse_move)
	var turn: float = -mouse_move.x * MOUSE_SENSITIVITY
	if linger_left > 0.0 or _free_looking():
		pivot.rotation.y = wrapf(pivot.rotation.y + turn, -PI, PI)   # only the camera swings round
	else:
		var held_back := possessed_type != "" and _turns_into(Basis(Vector3.UP, shown_yaw() + turn) * _fit)
		rotate_y(turn)                                                # you (or your prop) turn too
		if held_back:   # (no room for that: the view turns, and the prop stays as it is)
			visual_root.rotation.y = wrapf(visual_root.rotation.y - turn, -PI, PI)
	pivot.rotation.x = clampf(pivot.rotation.x - mouse_move.y * MOUSE_SENSITIVITY, LOOK_DOWN, LOOK_UP)


# Caught (Ted, Nov 28: "keep the camera right where you died for a few seconds, so you can look around very
# briefly and see what the hell happened to you"). The camera stays behind where you were, free to look round,
# while your new angel waits, frozen, at the angels' start. Space goes on at once.
const LINGER_TIME := 3.5   # (a first guess)
var linger_left := 0.0
var _linger_at := Transform3D.IDENTITY
var linger_go := true      # may you move when it ends? (not while the round is over, or an angel waits blindfolded)


# `view`: the camera pivot's place and aim (global), taken before you were moved.
# `back`: how far behind that spot the camera sits (a firework wants room to be seen whole).
func linger(view: Transform3D, seconds := LINGER_TIME, back := THIRD_PERSON_DISTANCE) -> void:
	_linger_at = view.orthonormalized()
	linger_left = seconds
	linger_go = true
	frozen = true
	pivot.top_level = true
	pivot.global_transform = _linger_at
	pivot.rotation.z = 0.0
	spring.position = Vector3.ZERO
	_set_boom(back)   # (looking back at the spot, whichever view you play in)
	visual_root.visible = true


# Back behind (or into) your own eyes. `go`: let you move again (not when the round ended meanwhile).
func end_linger(go := true) -> void:
	if not pivot.top_level:
		return
	linger_left = 0.0
	pivot.top_level = false
	pivot.rotation = Vector3.ZERO
	pivot.position = Vector3.ZERO
	_apply_camera()
	if go:
		frozen = false


# Looking around without turning:
# - demons do it by default (the camera orbits you); hold Shift and your body or
#   prop turns along with the view.
# - angels turn with the mouse like any shooter (so the crosshair stays true);
#   hold Alt to look around without turning.
func _free_looking() -> bool:
	if role == "demon" and guise_left <= 0.0:
		return not Input.is_action_pressed("run")
	return Input.is_action_pressed("free_look")


# An angel looking round at itself with Alt (Ted, Dec 7: "If you're in alt-spin to look at yourself as a hunter,
# you just forfeit your aim until you flip it back around"): while the view is swung off straight ahead, no throw,
# swing or skill goes anywhere, and main.gd hides the crosshair. It comes back once the view has swung home.
func aim_forfeit() -> bool:
	return body_role() == "angel" and linger_left <= 0.0 and not pivot.top_level and absf(pivot.rotation.y) > 0.02


# Which way the movement keys push: demons move relative to the camera (so you
# can glide your view while strafing); angels relative to their body.
func move_basis() -> Basis:
	var yaw := rotation.y + (pivot.rotation.y if body_role() == "demon" else 0.0)
	return Basis(Vector3.UP, yaw)


func toggle_view() -> void:
	first_person[role] = not first_person[role]
	_apply_camera()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_throw_cooldown = 0.3   # don't fire on the click that brings the window back (mouse_hold.gd takes the mouse once it is let go)
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		look(event.relative)
		return
	if event.is_action_pressed("toggle_view"):
		toggle_view()
		return
	# Taunts work even during the hiding period - trash talk is half the game.
	if event.is_action_pressed("taunt_random"):
		taunt()
		return
	if frozen:
		return
	if event.is_action_pressed("animate"):
		if not try_door():
			try_animate()
		return
	if event.is_action_pressed("minion_jump") and role == "demon" and is_instance_valid(minion):
		minion.jump()   # (no return: the same key is the angels' free look)
	if event.is_action_pressed("skill_1"):
		use_skill(0)
		return
	if event.is_action_pressed("melee"):
		if role == "angel":
			melee()
		return
	if event.is_action_pressed("rmb"):
		use_skill(1)
		return
	if event.is_action_pressed("shoot"):
		if body_role() == "angel":
			try_throw()   # on the click itself, not the next physics tick
		elif possessed_type == "":
			try_transform()
		else:
			# Already a prop: a quick tap switches props, a hold returns to demon form.
			_holding = true
			_hold_time = 0.0
	elif event.is_action_released("shoot") and role == "demon" and _holding:
		_holding = false
		hold_fraction = 0.0
		if _hold_time < hold_to_return():
			try_transform()


# ---- Out of a flight we go on the way we were going (Ted: "you should always maintain some momentum ... when flying, you keep going forward") ----
# In the air nobody brakes who lets go of every key. What was left: a flier still holding a key was braked from running to walking speed in a third of a
# second as soon as the flying ended, and whoever touched down stopped within a step or two. Any key, or Ctrl, and the feet have us again at once.
# First guesses, both.
const GLIDE_DRAG := 1.0        # m/s lost each second in the air after a flight, steering on (a dash's: dash_air_drag)
const GLIDE_DECEL := 14.0      # m/sÂ² that the ground takes off us then (walking: ground_decel, 35)
var _flown := false            # we flew, and haven't come to rest or walked since


# ---- Drawn smoothly on any screen (Ted, Dec 17: "There is a bit of skipping, as a demon falls. It's pretty bad") ----
# The game moves you 60 times a second (the physics step), but a screen draws 144 times a second on a fast PC, or
# 40 on a slow one: drawn where the last step left you, your view stood still for two or three pictures and then
# jumped. Walking it hardly shows; falling at 25 m/s each jump is 40 cm. So your camera and your own body (both
# under _smooth) are drawn where you were BETWEEN the last two steps, by how far into the next step this picture
# is: always a steady glide, at most one step (1/60 s) behind. Only how it is drawn: where you really are (what
# collides, what is sent to the host) is untouched, and _smooth is back at zero for every physics step. A jump
# that isn't movement (a teleport, a portal, the host putting you back) is drawn at once, never glided.
# tests/test_fall_smooth.gd measures it.
const SMOOTH_MAX := 3.0        # m in one step: more than that is a jump, not a glide
# Up a stair we trail the step (_step_lift, _step_ahead) and the view its own bob and lag (the spring's height): those are drawn between the
# steps too. Until Dec 26 only the move itself was, so with every stair the picture fell back a whole step and shot up again
# ("awful stuttering when I run up some stairs"): tests/test_stairs_smooth.gd.
var _tick_from := Vector3.ZERO
var _tick_to := Vector3.ZERO
var _trail_from := Vector3.ZERO     # what we trailed by before the last step, and after it
var _trail_to := Vector3.ZERO
var _spring_from := 0.0
var _spring_to := 0.0


func _physics_process(delta: float) -> void:
	_smooth.position = Vector3.ZERO   # (each step starts from where we really are)
	spring.position.y = _spring_to
	var from := global_position
	_trail_from = _step_ahead + Vector3.UP * _step_lift
	_spring_from = _spring_to
	if held:
		velocity = Vector3.ZERO
	else:
		var decoy: Node = minion if is_instance_valid(minion) else null
		if decoy != null:
			decoy.full_size(true)
			if _shove != null:
				_drew = _as_drawn()
		_physics_step(delta)
		if is_instance_valid(decoy):
			decoy.full_size(false)
			if _shove != null:
				decoy.passed_by(self)   # (as the real prop on its way tells it, knock.gd: it walks on through that. On us it stayed up, or fell over us. Dec 30)
	_tick_from = from
	_tick_to = global_position
	_trail_to = _step_ahead + Vector3.UP * _step_lift
	_spring_to = spring.position.y


func _process(_delta: float) -> void:
	var at := global_position
	if not at.is_equal_approx(_tick_to) or _tick_from.distance_to(_tick_to) > SMOOTH_MAX:
		_smooth.position = Vector3.ZERO   # (moved since the step, or a jump: as it is)
		spring.position.y = _spring_to
		return
	var left := 1.0 - Engine.get_physics_interpolation_fraction()
	var back := (_tick_from - _tick_to + _trail_from - _trail_to) * left + _step_ahead   # (_step_lift itself is on the body and the pivot)
	_smooth.position = global_transform.basis.inverse() * back   # (we only ever turn about up: exact)
	spring.position.y = lerpf(_spring_to, _spring_from, left)


func _physics_step(delta: float) -> void:
	if linger_left > 0.0:
		linger_left -= delta
		pivot.global_position = _linger_at.origin
		if linger_left <= 0.0 or (input_enabled and Input.is_action_just_pressed("jump")):
			end_linger(linger_go)
	_update_boom(delta)
	own_fade.step(delta, _prop_visual() if visual_root.visible and not pivot.top_level else null, shape_node, camera, spring.spring_length / maxf(cam_back, 0.01), _ghost_on)
	_throw_cooldown = maxf(_throw_cooldown - delta, 0.0)
	if _flames.emitting != (flying or hound_left > 0.0):
		_flames.emitting = flying or hound_left > 0.0   # (all fours: it goes up in flames behind you)
	if _rig:
		_rig.flying = flying
		_rig.hovering = hover_left > 0.0
		_rig.hound = hound_left > 0.0
		if (_flaps != null) != (hover_left > 0.0):
			if _flaps != null:
				_flaps.stop()
			_flaps = HoverFlap.sounds(self, hover_left + 1.0) if hover_left > 0.0 else null
		_rig.crouching = sneaking
		_rig.look = shown_look()
	_since_throw += delta
	_taunt_cooldown = maxf(_taunt_cooldown - delta, 0.0)
	melee_cd = maxf(melee_cd - delta, 0.0)
	skill_lock = maxf(skill_lock - delta, 0.0)
	for id in skill_cd:
		skill_cd[id] = maxf(skill_cd[id] - delta * (3.0 if powerup_left("quick_skills") > 0.0 else 1.0), 0.0)
	_tick_powerups(delta)
	if vanish_time > 0.0:
		vanish_time -= delta
		if vanish_time <= 0.0:
			vanish_over.emit()
	_ghostly(vanish_time > 0.0)
	if _out_of_cloud > 0:
		_up_through_a_cloud()
	_ride_along()
	prop_ride.before()
	if not CloudStep.vents.is_empty() and is_on_floor() and CloudStep.takes(role, possessed_type) and CloudStep.on_vent(global_position):
		bounce(CloudStep.VENT)
	var on_floor := is_on_floor()

	var controls_active := input_enabled and not frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var input_dir := Vector2.ZERO
	var want_run := false
	var want_jump := false
	var want_fly := false
	sneaking = false
	if not test_input.is_empty():
		# Automated tests drive movement here (headless mode can't capture the mouse).
		input_dir = test_input.get("dir", Vector2.ZERO)
		sneaking = test_input.get("sneak", false)
		want_run = test_input.get("run", false)
		want_jump = test_input.get("jump", false)
		want_fly = test_input.get("fly", false)
	elif controls_active:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		sneaking = Input.is_action_pressed("sneak")
		want_run = Input.is_action_pressed("run")
		want_jump = Input.is_action_just_pressed("jump")
		want_fly = _hold_key_down("fly")
	if stunned > 0.0:
		# Stunned stiff (Holy Word): no moving, jumping or flying.
		stunned -= delta
		input_dir = Vector2.ZERO
		want_run = false
		want_jump = false
		want_fly = false
	if _struck_down and on_floor:
		_struck_down = false   # back on the ground: free to fly again
	if burning > 0.0 and input_dir != Vector2.ZERO:
		# On fire: flailing about trying to cool off, you can't walk a straight line.
		var tt := Time.get_ticks_msec() / 1000.0
		var lurch := Vector2(1.3 * sin(tt * 2.1) + 0.6 * sin(tt * 7.3 + 1.3), 0.6 * sin(tt * 4.3 + 2.0))
		input_dir = (input_dir + lurch).limit_length(1.0)
	if feared > 0.0:
		# Panicking: run off in a blind scatter, roughly away from the demon.
		feared -= delta
		_fear_turn -= delta
		if _fear_turn <= 0.0 or _fear_dir == Vector3.ZERO:
			var away := Vector3(global_position.x - _fear_from.x, 0.0, global_position.z - _fear_from.z)
			if away.length() < 0.1:
				away = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			_fear_dir = away.normalized().rotated(Vector3.UP, randf_range(-1.1, 1.1))
			_fear_turn = randf_range(0.3, 0.7)
		var local := move_basis().inverse() * _fear_dir
		input_dir = Vector2(local.x, local.z).normalized()
		want_run = true
		want_jump = is_on_wall() and randf() < 0.1
		sneaking = false
		# ...and your aim shakes all over the place.
		var tt := Time.get_ticks_msec() / 1000.0
		var shake := Skills.FEAR_SHAKE * delta
		rotation.y += shake * (sin(tt * 5.3 + _fear_phase.x) + 0.6 * sin(tt * 11.7 + _fear_phase.y))
		pivot.rotation.x = clampf(pivot.rotation.x + shake * 0.6 * (sin(tt * 6.1 + _fear_phase.y) + 0.5 * sin(tt * 13.3 + _fear_phase.x)), LOOK_DOWN, LOOK_UP)
	_lie_over(delta)
	if not _leaves.is_empty():
		_past_leaves()
	if hanging:
		# (let go for a key pressed since we took it over, or because something moved or shoved us)
		_hang_walk = _hang_walk or input_dir == Vector2.ZERO
		_hang_fly = _hang_fly or not want_fly
		if (_hang_walk and input_dir != Vector2.ZERO) or want_jump or _jump_buffer > 0.0 or _yanked() or _shove != null or _rocket_burn > 0.0 \
				or not velocity.is_zero_approx() or global_position.distance_to(_hang_at) > 0.01:
			hanging = false
		else:
			input_dir = Vector2.ZERO
			want_fly = want_fly and _hang_fly
	if hound_left > 0.0:
		_on_fours(delta)
	if guise_left > 0.0:
		_wear_guise(delta)
	_move_dir = input_dir
	_steer_minion()
	_settle_view(delta, input_dir)

	_update_crouch()

	# Hatred always refills; flying spends it faster than it refills (unless boosted).
	if role == "demon":
		flying = want_fly and "fly" in loadout["demon"] and not frozen and hatred > 0.5 and skill_lock <= 0.0 and not _struck_down and hound_left <= 0.0 and guise_left <= 0.0 \
				and not (want_fly and SlowGround.chained(role, global_position))
		hatred += HATRED_REGEN * hatred_regen_multiplier * GameRules.f("hatred_regen") * TeamLean.mult("demon", "hatred") * delta
		if flying:
			hatred -= HATRED_FLY_DRAIN * GameRules.f("fly_drain") * delta
		hatred = clampf(hatred, 0.0, HATRED_MAX)
	else:
		flying = false
	hanging = hanging and not flying

	# (a shove goes on till it's spent, or we move by ourselves)
	if _by_itself and _shove != null and (_own_way() or want_jump or sneaking or _wet > 0.0):
		_stop_bouncing()
	if _own_way() or want_jump:
		_end_shove(true)
		_let_go_through()
	elif _bounces_off(on_floor):
		_by_itself = true
		shove(Vector3.ZERO, true)
	elif _shove == null and not _went_through.is_empty() and not _on_a_path():   # (on a belt goods go through each other: _ride_along sees to it)
		let_go_past(false)

	var dragged := _drag(delta)
	# Walking speed is everything except the dash momentum riding on top of it.
	var current := Vector2(velocity.x, velocity.z) - _momentum
	_ladder_cool = maxf(_ladder_cool - delta, 0.0)
	if _mantle_time > 0.0:
		_mantle_step(delta)
		move_and_slide()
		if _mantle_time <= 0.0:
			_mantle_down = false
			if not _mount_geo.is_empty():   # (came down over a ladder's top: now we're on it)
				_ladder = _mount_geo
				_mount_geo = {}
		return
	# Ladders (Ted, Dec 6): walk into one (or jump at it) to get on; off at the top, the bottom or a side.
	var jump_held: bool = test_input.get("jump_held", test_input.get("jump", false)) if not test_input.is_empty() else (controls_active and Input.is_action_pressed("jump"))
	_wet = DeepWater.depth_at(get_tree(), global_position)
	if not _ladder.is_empty() and not _may_climb():
		_let_go()
	elif _ladder.is_empty() and _ladder_cool <= 0.0 and _may_climb():
		_try_ladder(input_dir, want_jump)
	if _pull_time > 0.0:
		_pull_step(delta)
		running = false
	elif _shove != null:
		_shove.step(delta, _ride_step)
		running = false
	elif _dash_time > 0.0:
		_dash_step(delta)
		running = false
	elif not _ladder.is_empty():
		_climb_step(delta, input_dir, jump_held, sneaking)
		running = false
	else:
		if flying:
			# Thrust up against plain gravity; WASD steers like any other time in the air.
			var g_fly: float = gravity * tuning["gravity_scale"] * GameRules.f("gravity")   # (the rule used to count twice here)
			# Already falling? Catch yourself much harder, so the fall stops quickly
			# (taking off from the ground or a jump feels the same as before).
			var thrust := FLY_THRUST * GameRules.f("fly_lift") * (FLY_CATCH_BOOST if velocity.y < 0.0 else 1.0)
			velocity.y = minf(velocity.y + (thrust - g_fly) * delta, FLY_MAX_RISE * GameRules.f("fly_rise"))
			_fall_speed = 0.0
		elif (not on_floor or _hopping and velocity.y > 0.0) and not hanging:
			var g: float = gravity * tuning["gravity_scale"] * GameRules.f("gravity")
			if (velocity.y <= 0.0 or _hopping) and Bounce.bounces(possessed_type):   # (a ball comes down as the real one does: only the jump itself is ours)
				_arc = velocity.y
				velocity.y = Bounce.falls(possessed_type, velocity.y, delta)
				_arc = (_arc - velocity.y) * 0.5
			else:
				if velocity.y < 0.0:
					g *= tuning["fall_multiplier"]   # fall faster than you rise: less floaty
				velocity.y -= g * delta
			_fall_speed = maxf(_fall_speed, -velocity.y)
		if _wet > 0.0 and not flying and not hanging:
			_swim(delta, jump_held and stunned <= 0.0, on_floor)
		_rocket_left = maxf(_rocket_left - delta, 0.0)
		if _rocket_burn > 0.0:   # (a rocket under us: straight up while it burns, whatever else is going on)
			_rocket_burn -= delta
			velocity.y = maxf(velocity.y, PropAnims.ROCKET_SPEED)
			_fall_speed = 0.0
		if hover_left > 0.0:
			_hover(delta, on_floor)
		# A little forgiveness: jump just after running off a ledge, or press it just
		# before landing. (Same jump either way.)
		_coyote = tuning["coyote_time"] if on_floor else _coyote - delta
		_jump_buffer = (tuning["jump_buffer"] if not _hopping else HOP_BUFFER) if want_jump else _jump_buffer - delta
		if _jump_buffer > 0.0 and (_wet_jump(on_floor) if _wet > 0.0 else (on_floor or (_coyote > 0.0 and (velocity.y <= 0.0 or _hopping)))) and not flying:
			# (a rule's "jump height" x2 means twice as high: the take-off speed goes up by its square root)
			var jump_rule := sqrt(GameRules.f("angel_jump" if role == "angel" else "demon_jump"))
			var hops := velocity.y if _hopping else 0.0
			velocity.y = maxf((Skills.LEAPER_JUMP * sqrt(GameRules.f("leap_jump")) if _is_leaper() else tuning["jump_velocity"]) * jump_rule, hops)
			_hopping = false
			if _wet > 0.0:   # (as high over the water as you'd jump standing on it)
				velocity.y = DeepWater.leap(velocity.y, _wet, gravity * tuning["gravity_scale"] * GameRules.f("gravity"))
			_out_of_water = _wet > 0.0
			_leaping = _is_leaper()
			_jump_buffer = 0.0
			_coyote = 0.0
			if _leaping:
				leapt.emit()

		_update_sprint(delta, want_run and not sneaking and input_dir != Vector2.ZERO)

		var direction := move_basis() * Vector3(input_dir.x, 0.0, input_dir.y)
		direction.y = 0.0
		direction = direction.normalized()
		var speed := ANGEL_SPEED * GameRules.f("angel_speed") * TeamLean.mult("angel", "speed") if role == "angel" else demon_walk(possessed_type)
		if hovering():
			speed *= Skills.HOVER_STEER
		if burning > 0.0:
			speed *= maxf(1.0 - (1.0 - Skills.FIRE_SLOW) * GameRules.f("fire_slow"), 0.1)
		if hound_left > 0.0:
			speed *= Skills.hound_speed()
		if guise_left > 0.0:
			speed = minf(speed, ANGEL_SPEED * GameRules.f("angel_speed"))   # (an angel that outran the angels...)
		if running:
			speed *= RUN_MULTIPLIER
		elif sneaking:
			speed *= SNEAK_MULTIPLIER
		if _tips != null and _tips.going != Vector2.ZERO:   # (going over: not much steering in that)
			speed *= Tipping.STEER
		if dragged != Vector3.ZERO:
			speed *= DRAG_STEER
		# Accelerate toward the wanted speed instead of snapping to it: gives weight.
		var target := Vector2(direction.x, direction.z) * speed
		var rate: float
		if flying:
			_flown = true
		elif on_floor and (input_dir != Vector2.ZERO or sneaking or current.length() < 0.1):
			_flown = false
		if (not on_floor or _flown) and input_dir == Vector2.ZERO:
			rate = 0.0                     # no keys held in the air: keep your momentum
			target = current
			if on_floor and _flown:
				target = Vector2.ZERO
				rate = GLIDE_DECEL
			elif flying and current.length() > speed:
				# (...but flying isn't free running: with Shift let go you ease back to flying speed, Dec 20. A run-up
				# used to carry you at running speed for the whole flight, and cost no running stamina at all)
				target = current.limit_length(speed)
				rate = tuning["air_accel"]
		elif not on_floor:
			rate = Skills.LEAP_AIR_ACCEL if _leaping else (Skills.LEAPER_AIR_ACCEL if _is_leaper() else tuning["air_accel"])
			if _flown and not flying and current.length() > speed and current.dot(target) > 0.0:
				# (still holding the way we fly: we come round to where we steer, and lose the speed only slowly)
				current = current.limit_length(maxf(current.length() - GLIDE_DRAG * delta, speed))
				target = target.normalized() * current.length()
		elif target.length() < current.length():
			rate = tuning["ground_decel"]
		else:
			rate = tuning["ground_accel"]
		if on_floor and _on_ice:
			rate *= ICE_GRIP   # ice: hard to get going, harder to stop or turn
			if target.length() < current.length() or current.normalized().dot(target.normalized()) < 0.7:
				rate *= ICE_STOP   # (stopping and turning slide even further: Nov 24, "slightly slipperier")
			# Running and turning hard on ice: you slip and fall for a moment.
			if current.length() > ICE_SLIP_SPEED and target.length() > 0.5 and current.normalized().dot(target.normalized()) < -0.2 \
					and _slip_cooldown <= 0.0 and stunned <= 0.0:
				slip()
		current = current.move_toward(target, rate * delta)
		_update_dash_momentum(delta, input_dir, on_floor)
		velocity.x = current.x + _momentum.x
		velocity.z = current.y + _momentum.y
	if hover_left > 0.0 and (_dash_time > 0.0 or _pull_time > 0.0 or _stomping or _shove != null or not _ladder.is_empty() or role != "angel"):
		hover_left = 0.0   # (something else has us now)
	_leap_peak = global_position.y if is_on_floor() else maxf(_leap_peak, global_position.y)
	if _stomping:
		clear_dash()
		velocity = Vector3(0.0, -Skills.STOMP_SPEED, 0.0)
	var before_slide := velocity
	var floored := is_on_floor()
	var pos_before := global_position
	_face_home(delta, _shove == null and _kept_upright(), input_dir)
	_sync_shape()
	if hanging:
		velocity = Vector3.DOWN * 0.5   # (only to feel whether there's a floor or a ride under us)
	var brush := _push_through(delta)
	var pushed := velocity
	var tips: Vector3 = _tips.push(shown_yaw()) if _tips != null and _shove == null else Vector3.ZERO   # (over the edge it goes over on, or off what doesn't hold it)
	tips += dragged
	velocity += tips
	velocity.y += _arc   # (as far as the real ball gets in this step: bounce.gd)
	HoopPlay.let_in(self, possessed_type, _hoops)
	var rests := global_position
	if not _stone.is_empty() and _to_go > DEEP_IN and _shove == null:
		velocity.y = minf(velocity.y, 0.0)   # (that far in, nobody goes up through the stone)
	var going := velocity
	move_and_slide()
	if _thrown_aside(rests, going, delta):
		_step_again(rests, going, delta)
	if _pressed_into_a_wall(rests, delta):
		global_position = rests
		velocity = going
		move_and_slide()
	if floored and _shove == null:
		out_of_floor(self, rests)
	_hop(floored, pushed, pos_before)
	if possessed_type != "" and _shove == null and not flying and get_platform_velocity() == Vector3.ZERO:
		var still := Vector2(velocity.x, velocity.z).length() < 0.01 and Vector2(pushed.x, pushed.z).length() < 0.01 and tips == Vector3.ZERO
		if still and floored and is_on_floor() and global_position.distance_to(rests) < AT_REST:
			# (squeezed between a shelf and the board over it, the engine works us sideways a hair a step, for ever: a real one is still)
			global_position = rests
		elif pushed.y < 0.01 and _stood_at.distance_to(rests) < 1.0:
			# (taken over where the real one stands partly in something, an outhouse in a tree line's leaves: the engine works us out of
			# there at once, up to 50 cm aside or 20 down into the floor, whichever it feels first. The real one stays, so do we. Dec 26)
			var sunk := pressed_down(self, rests)
			if still and _stood_at.distance_to(rests) < AT_REST and (sunk or global_position.y > rests.y - 0.01):
				global_position = rests
				velocity.y = maxf(velocity.y, -1.0)   # (with nothing under us we fall all the same, two steps later)
			elif sunk and floored:
				global_position.y = rests.y   # (walking off from there: sideways only)
	if possessed_type != "" and get_platform_velocity() == Vector3.ZERO and rests.y - global_position.y > going.length() * delta + floor_snap_length + PRESSED_DOWN:
		global_position.y = rests.y   # (further down than we were going: pressed there by what we are in. See _find_stone)
	if tips != Vector3.ZERO:   # (that is not our own speed)
		var own := pushed
		if is_on_wall() and own.dot(get_wall_normal()) < 0.0:
			own = own.slide(get_wall_normal())
		velocity.x = own.x
		velocity.z = own.z
	if not _hoops.is_empty() and _shove == null and not hanging and HoopPlay.moved(self, possessed_type, pos_before, delta):   # (a shove's stand-in does it for us: knock.gd)
		clear_dash()
	if floored and not flying and _shove == null and is_on_wall() and Vector2(pushed.x, pushed.z).length() > 0.05:
		_slide_on(pushed, rests, delta)   # (however slow: stopped every step, we never get any faster)
		if Vector2(pushed.x, pushed.z).length() > 0.5:
			_try_step_up(pushed, delta)
	elif floored and dragged.length() > 0.5 and _shove == null and is_on_wall():
		_try_step_up(dragged, delta)   # (a curb holds the real things in an orb no more than this)
	velocity.x /= brush
	velocity.z /= brush
	if not _stone.is_empty():
		_keep_to_the_way_out(rests)
	if hanging:
		global_position = _hang_at
		velocity = Vector3.ZERO
	if _shove == null:
		_fit_to_gaps(delta, global_position - pos_before)
	_note_struggle(delta, global_position - pos_before)
	_ride_check()
	prop_ride.after()
	# (stepping up pops us up a little: the camera and body catch up smoothly)
	_step_ahead = _step_ahead.move_toward(Vector3.ZERO, delta * STEP_AHEAD_BACK)
	if _step_lift < 0.0:
		_step_lift = minf(_step_lift + delta * maxf(-_step_lift * STEP_CATCH_UP, 3.0), 0.0)
		visual_root.position.y = _step_lift
		pivot.position.y = _pivot_base + _step_lift - _pivot_low
	_slip_cooldown = maxf(_slip_cooldown - delta, 0.0)
	_on_ice = false
	if is_on_floor():
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 0.4)
		q.exclude = _not_us()
		var under := get_world_3d().direct_space_state.intersect_ray(q)
		_on_ice = not under.is_empty() and under["collider"] is Node and (under["collider"] as Node).is_in_group("ice")
	if _shove == null:
		_check_bumps(pushed)
	if not hanging:   # (a real fixed prop doesn't slide off anybody)
		_slide_off_heads()
	if _shove != null:
		_shove.after(delta)
	_dash_grab = maxf(_dash_grab - delta, 0.0)
	if role == "angel" and not is_on_floor() and is_on_wall() and (input_dir != Vector2.ZERO or _dash_grab > 0.0) and not frozen and _ladder.is_empty():
		_try_ledge_grab()
	current = Vector2(velocity.x, velocity.z)
	if _momentum != Vector2.ZERO and is_on_wall():
		# Ran into something: keep only the momentum we're actually still moving with.
		var heading := _momentum.normalized()
		_momentum = heading * clampf(current.dot(heading), 0.0, _momentum.length())
	if is_on_floor() and (_leaping or _stomping) and velocity.y <= 0.0:
		if _stomping:
			# Cloud Stomp landed: the host / practice game decides who it hurts.
			# (point.y = the highest we got: the higher, the harder it hits)
			var top := Vector3(global_position.x, maxf(_leap_peak, global_position.y), global_position.z)
			skill_used.emit("stomp", global_position, Vector3.DOWN, top, -1)
		_leaping = false
		_stomping = false
	if burning > 0.0:
		burning -= delta
		throw_stamina = maxf(throw_stamina - Skills.fire_blessing_burn() * delta, 0.0)   # (0 unless the Custom rule is on: Ted, Dec 13)

	blinded = maxf(blinded - delta, 0.0)
	_tip_step(delta)
	_update_prop_pose(delta, _kept_upright())
	_update_head_bob(delta, current.length())
	_update_camera_juice(delta, input_dir)
	_update_throw_stamina(delta)
	_anim_cd = maxf(_anim_cd - delta, 0.0)
	_door_hint_left -= delta
	if _door_hint_left <= 0.0:
		_door_hint_left = 0.2
		door_hint = _door_hint()

	if role == "angel":
		# Holding the button keeps throwing, but slowly (each click throws straight away, in _unhandled_input).
		var shoot_held: bool = test_input.get("shoot", false) if not test_input.is_empty() 				else controls_active and Input.is_action_pressed("shoot")
		if shoot_held and _since_throw >= hold_throw_every():
			try_throw()
		return

	if _holding:
		_hold_time += delta
		hold_fraction = minf(_hold_time / hold_to_return(), 1.0)
		if _hold_time >= hold_to_return():
			_holding = false
			hold_fraction = 0.0
			unpossess()
	var aim := _aim_prop(spring.spring_length + POSSESS_REACH)
	var hovered: Node3D = null
	if not aim.is_empty() and aim["collider"].is_in_group("prop"):
		hovered = aim["collider"]
	_set_hover(hovered)
	look_target_type = hovered.get_meta("prop_type") if hovered else ""


# Is the key for this "hold" skill (e.g. Fly) held down? Q for slot 1, right click for slot 2.
func _hold_key_down(id: String) -> bool:
	var lo: Array = loadout[role]
	return (lo[0] == id and Input.is_action_pressed("skill_1")) \
			or (lo[1] == id and Input.is_action_pressed("rmb"))


# The dash burst: a straight line at full speed, whichever way it was aimed.
# Gravity waits until it's over. What's left afterwards is momentum.
func _dash_step(delta: float) -> void:
	_dash_time -= delta
	velocity = _dash_dir * tuning["dash_speed"] * Skills.dash_speed_mult()
	if _dash_time > 0.0:
		return
	var carry: float = tuning["dash_carry"]
	var going := Vector2(velocity.x, velocity.z) * carry
	velocity.y *= carry
	# The walking part starts from nothing: all the sideways speed is momentum now.
	velocity.x = going.x
	velocity.z = going.y
	_set_momentum(going)


# Dash momentum follows where you steer (the keys you hold, turned by where you
# face), and steering is what costs it. Every bit of turning takes a share of the
# momentum the dash gave you: turned slowly, a full 180 costs only dash_turn_loss
# of it; at dash_sharp_turn degrees per second or faster a 180 costs all of it.
# Swapping keys (strafing) is an instant turn, so it always costs the most.
func _update_dash_momentum(delta: float, input_dir: Vector2, on_floor: bool) -> void:
	var speed := _momentum.length()
	if speed <= 0.0:
		return
	if _shove_left:   # (not ours to steer: else a push from the side would be a push ahead, and running faster)
		speed -= (tuning["dash_ground_drag"] if on_floor else tuning["dash_air_drag"]) * delta
		_momentum = _momentum.normalized() * speed if speed > 0.1 else Vector2.ZERO
		return
	if input_dir != Vector2.ZERO:
		_steer_local = input_dir.normalized()
	var steer3 := move_basis() * Vector3(_steer_local.x, 0.0, _steer_local.y)
	var steer := Vector2(steer3.x, steer3.z).normalized()
	var turned := absf(_momentum.angle_to(steer))
	if turned > 0.0001:
		var sharp := deg_to_rad(maxf(tuning["dash_sharp_turn"], 1.0))
		var cost := lerpf(tuning["dash_turn_loss"], 1.0, clampf(turned / delta / sharp, 0.0, 1.0))
		speed -= _momentum_ref * cost * turned / PI
	speed -= (tuning["dash_ground_drag"] if on_floor else tuning["dash_air_drag"]) * delta
	_momentum = steer * speed if speed > 0.1 else Vector2.ZERO


# Knocked back (the Pokey Cactus's spine: Ted, Dec 6): a sideways shove carried as momentum, like the end of a dash,
# so it slides off as a dash's does; and a little hop.
func knock(push: Vector3) -> void:
	_let_go()
	_end_shove()
	_set_momentum(Vector2(push.x, push.z))
	velocity.x = push.x
	velocity.z = push.z
	velocity.y = maxf(velocity.y, push.y)


func _set_momentum(m: Vector2, of_a_shove := false) -> void:
	_momentum = m
	_shove_left = of_a_shove
	_momentum_ref = m.length()
	var local := global_transform.basis.inverse() * Vector3(m.x, 0.0, m.y)
	_steer_local = Vector2(local.x, local.z).normalized()


# ---- Shoved as a prop (Dec 22): somebody ran into us, or hit us ----
# Standing still we go just as the real prop would (shoved.gd), and lie just as it came to rest until we move. On the move
# ourselves (running, jumping, flying) we're only pushed off course, as a dash's end carries us; and we can move off out of
# a shove at any time, keeping the speed it gave us.
const SHOVE_KEEP := 10.0       # m/s of a shove we keep, at most, once we move by ourselves (first guess)
var _shove: RefCounted = null  # the shove we're going with
var _hoops := []               # basketball hoops our cylinder is let past, being a ball (hoop_play.gd)
var _went_through := []        # bodies it took us through: they don't push us off where we lie, till we are past them (shoved.gd past) or move
var _lies_as_left := false     # we haven't moved since the last one


# `impulse`: as knock.gd hit(). The host (or practice) decides it: main.bump.
# `drops`: what we stood on has gone from under us, goods on a belt or in a cabin too. Then we fall as a real one does (held_up.gd, main.gd _fall_off),
# straight down and with the little hop, till we are on the belt ourselves (Dec 26: the belt had us along with it already in the air).
func shove(impulse: Vector3, drops := false) -> void:
	if possessed_type == "" or _prop_visual() == null or PropLib.is_fixed(possessed_type) or _pull_time > 0.0:
		return
	if _own_way():
		var dv := impulse * GameRules.f("knock") / PropLib.shove_mass(possessed_type)
		_carry_on(Vector2(dv.x, dv.z))
		return
	if _shove == null:
		clear_dash()
		_slim(true)
		_shove = Shoved.new(self, possessed_type, shown_yaw(), Basis(Vector3.UP, _fit_turn) * _tumble, _pose_lift, drops)
	_by_itself = _by_itself and impulse == Vector3.ZERO
	_shove.hit(impulse)


# ---- Being a ball (Dec 29, Sara: "All balls ... should bounce up and down": bounce.gd) ----
# Come down as one, from a jump, a ledge or a pad, we bounce as the real one does, each time lower, till we roll and lie still. Without a key pressed the
# ball's own code has us from the moment we fall (as a shove has: it can't be told from the real one); steering, we go by the same law. Any key, a jump
# or Ctrl and we are on our own way again; with Ctrl held we land dead.
const HOP_BUFFER := 0.3     # s: a jump pressed so long before the next touch still counts, bouncing (first guess: half a hop)
var _by_itself := false     # what we go with isn't somebody's shove, but our own fall
var _hopping := false       # steering: we have touched the floor and come up off it again
var _arc := 0.0             # m/s that this step goes faster upward than our speed at its end
var _thuds: AudioStreamPlayer3D
var _thud_till := 0.0       # s: so long no quieter one is heard...
var _thud_loud := 0.0       # ...than this


# Falling, with no key pressed and nothing else that has us?
func _bounces_off(on_floor: bool) -> bool:
	return _shove == null and not on_floor and velocity.y < -Bounce.LEAST and Bounce.bounces(possessed_type) and _prop_visual() != null \
			and not (sneaking or hanging or frozen or _fit_on or _leaping or _stomping or _yanked()) and _drag_left <= 0.0 \
			and _mantle_time <= 0.0 and _ladder.is_empty() and _wet <= 0.0 and not _on_a_path()


# On by ourselves, with the speed the ball had, as if we had been walking.
func _stop_bouncing() -> void:
	var going: Vector3 = _shove.speed()
	_hopping = _shove.in_the_air()
	if _hopping:
		_coyote = 0.0   # (what was left of it from the edge we came off: that was a jump in mid-air)
	_end_shove()
	_slim(false)
	_lies_as_left = false
	velocity = going


# After our move: down on the floor in it, up again?
func _hop(floored: bool, went: Vector3, from: Vector3) -> void:
	var arc := _arc
	_arc = 0.0
	if _shove != null or not Bounce.bounces(possessed_type) or flying or hanging or not _ladder.is_empty():
		_hopping = false
		return
	if not is_on_floor():
		velocity.y -= arc
		if not floored and is_on_wall() and Bounce.hits_a_wall(went, velocity):
			_thud_of_ours(Vector2(went.x, went.z).length() / 6.0)
		return
	if floored and went.y > 0.0:
		return   # (up from there in this very step, and something is right over us)
	_hopping = false
	if floored or _wet > 0.0 or _stomping:
		return
	var along := Bounce.along(velocity, get_floor_normal())
	var hits := Bounce.lands(possessed_type, went.y + arc * 2.0, from.y - global_position.y)
	var up := Bounce.up_again(possessed_type, hits + along)
	if up > 0.0:
		_thud_of_ours(hits / 10.0)   # (landing dead too: the others hear it come down)
		if not sneaking:
			_hopping = true
			velocity.y = along + up


# As the real one is heard; on everybody else's screen: knock_heard.gd.
func _thud_of_ours(loud: float) -> void:
	if _thuds == null:
		_thuds = Shoved.Knock.thud_voice()
		add_child(_thuds)
	var now := Time.get_ticks_msec() / 1000.0
	loud = minf(loud, 1.0)
	if now < _thud_till and loud <= _thud_loud:   # (knock.gd _thump)
		return
	_thud_till = now + Shoved.Knock.thud_lasts(possessed_type)
	_thud_loud = loud
	Shoved.Knock.thud(_thuds, possessed_type, loud)


# (main.gd: what we run into meanwhile, the prop we look like runs into)
func goes_with_a_shove() -> bool:
	return _shove != null


# How fast a demon walks in their own body ("") or looking like that prop: we, and our decoy (minion.gd. Dec 27: it went by neither the Custom rule nor the help).
static func demon_walk(type_name: String) -> float:
	return PropLib.speed(type_name) * GameRules.f("demon_speed") * TeamLean.mult("demon", "speed")   # (team ahead: Fleet Feet)


# Moving by ourselves (as of the last step)?
func _own_way() -> bool:
	return _move_dir != Vector2.ZERO or flying or _jump_buffer > 0.0 or _dash_time > 0.0 or _rocket_burn > 0.0


func _carry_on(more: Vector2) -> void:
	var m := (_momentum + more).limit_length(SHOVE_KEEP)
	velocity.x += m.x - _momentum.x
	velocity.z += m.y - _momentum.y
	_set_momentum(m, true)


# `keep`: go on by ourselves with the speed it had (else we stop where we are, and lie as we do).
func _end_shove(keep := false) -> void:
	if _shove == null:
		return
	var going: Vector3 = _shove.speed()
	_by_itself = false
	let_go_past(true)
	if _shove.rests_by_a_bank():
		_stood_at = global_position   # (the slant behind a ledge is there for us again now, and pushed us off the ledge. Dec 27)
	_shove.end()
	_shove = null
	velocity = Vector3(0.0, going.y if keep else 0.0, 0.0)
	_lies_as_left = true
	if keep:
		_slim(false)
		_carry_on(Vector2(going.x, going.z))


# (somebody or something else now)
func _forget_shove() -> void:
	_end_shove()
	_slim(false)
	_let_go_through()
	_lies_as_left = false


# Going with a shove our own box is a little slimmer, till we move by ourselves: the real prop slides past the edge of a door
# frame it is a few cm into (knock.gd OVERLAP_IN), and ours used to catch there, so a door shutting on a barrel left the real
# one and a disguise in different places (Dec 24). What stops the prop stops its stand-in (shoved.gd), and that stops us.
const SLIMMER := 0.07         # m, all round (knock.gd: OVERLAP_IN and the hair its sweep leaves)
var _slim_by := 0.0
var _slim_shape: Shape3D
var _slim_at := Transform3D()
var _drew := Transform3D()     # our box as it was drawn when this step began, from where we stood
var _full := false             # ...but not just now


func _slim(on: bool) -> void:
	if possessed_type == "" or on == (_slim_by > 0.0):
		return
	_slim_by = 0.0
	shape_node.shape = PropLib.make_shape(possessed_type)
	if on:
		var slim: Array = Shoved.slimmer(possessed_type, SLIMMER)
		shape_node.shape = slim[0]
		_slim_by = slim[1]
		_slim_shape = slim[0]
		_drew = _as_drawn()
	_full = false
	_sync_shape()


func _as_drawn() -> Transform3D:
	return global_transform.affine_inverse() * (solid_shape()[1] as Transform3D)


# That is for our own way only. Our decoy is the one other body that moves about in our game, and it meets us as we look, as it does the real prop: it
# sank up to 14 cm into whoever had been shoved, low as they were, and a dish that rocked didn't lift it, so it got over them another way than over the
# real one (Dec 30). For its step (minion.gd) our box is as big as what we look like, and rocks with it; for ours, so does its. (Of a real one that has just
# gone on, the engine tells the others in the next step. So with us: as we were drawn before this one, or the decoy gets up on us otherwise.)
func full_size(on: bool) -> void:
	if _slim_by <= 0.0 or on == _full:
		return
	_full = on
	if on:
		_slim_at = shape_node.transform
		shape_node.shape = PropLib.make_shape(possessed_type)
		shape_node.transform = _drew
	else:
		shape_node.shape = _slim_shape
		shape_node.transform = _slim_at


# A prop may stand well inside something solid: on an early Ash Island a ribcage, a table and a big box stood 0.7 m in the stone ledges. Nothing moves
# the real one, but us the engine works out of there in one step, by the shortest way, and for something 65 cm tall in a stone that goes down to the
# ground that is straight down: 60 to 80 cm under the floor for good, where the host took us for a cheater (Dec 22). Standing still we have been held
# there since Dec 26 (_stood_at), but whoever flew, jumped, was shoved or came out of the air with a key held went under all the same, and nobody could
# walk away from there (Dec 29). So that stone lets us be till we are out of it: towards the nearest way out we may go, and never further in.
# (A house whose floor we stand on can't: its walls and its floor are one body. There we only aren't pressed down: PRESSED_DOWN.)
const STONE_FROM := 0.002    # m in it: less is only touching
const WAY_OUT := 3.0         # m: as far as a way out is looked for (first guess)
const WAY_STEP := 0.1
const DEEP_IN := 0.3         # m still to go, or more: no jumping or flying up through it (first guess)
const PRESSED_DOWN := 0.05   # m down in a step, over what our own speed and the feeling for the floor may take us
var _stone: Array[PhysicsBody3D] = []   # what we are in like that
var _way_out := Vector3.ZERO
var _to_go := 0.0
var _stone_box := Transform3D()         # our box when we last looked


func _find_stone() -> void:
	_forget_stone()
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var q := _stone_query(Vector3.ZERO)
	var all := {}
	for hit in space.intersect_shape(q, 64):
		all[hit["collider"]] = hit["rid"]
	for b: Object in all:
		if not Rides.ConveyorBelt.is_wall(b):
			continue
		var others := _not_in_way()
		for o: Object in all:
			if o != b:
				others.append(all[o])
		q.exclude = others
		if _pushes(space, q, false):
			q.transform.origin.y -= 0.03
			if not _pushes(space, q, true):
				_stone.append(b)
			q.transform.origin.y += 0.03
	if not _stone.is_empty() and not _look_for_a_way_out():
		_stone.clear()
	for b in _stone:
		add_collision_exception_with(b)


# Would what is in our box push us up, or (not up) down or aside?
func _pushes(space: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, up: bool) -> bool:
	var met := space.collide_shape(q, 32)   # (pairs: from how deep in, to where it ends)
	for i in range(0, met.size() - 1, 2):
		var out := met[i + 1] - met[i]
		if out.length() > STONE_FROM and (out.normalized().y >= cos(floor_max_angle)) == up:
			return true
	return false


func _stone_query(off: Vector3) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape_node.shape
	q.transform = shape_node.global_transform.translated(off)
	q.collision_mask = collision_mask
	q.exclude = _not_us()
	return q


# Our box, so far from here: out of the stone?
func _out_of_stone(off: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_shape(_stone_query(off), 64).any(func(hit: Dictionary) -> bool: return hit["collider"] in _stone)


# The nearest way out that is level, and best one that doesn't end in something else.
func _look_for_a_way_out() -> bool:
	_way_out = Vector3.ZERO
	_stone_box = shape_node.global_transform
	var b := Basis(Vector3.UP, shown_yaw()) * _fit
	for k in roundi(WAY_OUT / WAY_STEP):
		var far := (k + 1) * WAY_STEP
		if _way_out != Vector3.ZERO and far > _to_go + 0.5:
			break
		for i in 16:
			var to := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			if not _out_of_stone(to * far):
				continue
			var room := _pose_clear(b, global_position + to * far + Vector3.UP * 0.1, 0.0, true)
			if room or _way_out == Vector3.ZERO:
				_way_out = to
				_to_go = far
			if room:
				return true
	return _way_out != Vector3.ZERO


# After our move from `rests`: not further in than we were, and once we are out it is as solid as ever.
func _keep_to_the_way_out(rests: Vector3) -> void:
	_stone = _stone.filter(func(b) -> bool: return is_instance_valid(b))
	if _shove != null:   # (we go where the real one would, further in as well, and look again once it has us there)
		_to_go = INF
		return
	if _to_go == INF and (_out_of_stone(Vector3.ZERO) or not _look_for_a_way_out()):
		_forget_stone()
	if _stone.is_empty() or shape_node.global_transform.is_equal_approx(_stone_box):
		return
	var on := (global_position - rests).dot(_way_out)
	if on < 0.0:
		global_position -= _way_out * on
		velocity -= _way_out * minf(velocity.dot(_way_out), 0.0)
	var left := maxf(_to_go - maxf(on, 0.0), 0.0)
	if _out_of_stone(Vector3.ZERO):
		_forget_stone()
		return
	if _out_of_stone(_way_out * left):
		_to_go = left
	else:   # (along the stone, and there it goes further in)
		global_position = Vector3(rests.x, minf(global_position.y, rests.y), rests.z)
		velocity.y = minf(velocity.y, 0.0)
		if not _out_of_stone(_way_out * _to_go) and not _look_for_a_way_out():   # (we turned)
			_forget_stone()
	_stone_box = shape_node.global_transform


func _forget_stone() -> void:
	for b in _stone:
		if is_instance_valid(b) and not (b in _went_through or b in _shells or _pinned_by.has(b)):
			_feel(b)
	_stone.clear()


# The box we are to a door swinging at us (door_leaf.gd): the prop's own, just as it is drawn, rocking and all, as a real one's is.
func solid_shape() -> Array:
	return PropLib.solid_shape(possessed_type, Transform3D(Basis(Vector3.UP, shown_yaw()), global_position), prop_pose())


# The shell we just left (main._make_shell): we walk straight out of it, for as long as it is there.
var _shells := []
func let_past(b: PhysicsBody3D) -> void:
	add_collision_exception_with(b)
	_shells = _shells.filter(func(s) -> bool: return is_instance_valid(s))
	_shells.append(b)


func let_go_past(by_an_edge: bool) -> void:
	for b in Shoved.past(self, shape_node, _went_through, by_an_edge):
		_went_through.erase(b)
		if not _pinned_by.has(b) and not b in _shells:
			_feel(b)


func _let_go_through() -> void:
	for b in _went_through:
		if is_instance_valid(b) and not _pinned_by.has(b):
			_feel(b)
	_went_through.clear()
	remove_meta("leans")


# Stop any dash and drop its momentum (caught, yanked, moved by the host...).
func clear_dash() -> void:
	_dash_time = 0.0
	_momentum = Vector2.ZERO


# Being yanked somewhere by the angels (vacuum orb).
func _pull_step(delta: float) -> void:
	_pull_time -= delta
	var to := _pull_target - global_position
	if to.length() < 0.8:
		_pull_time = 0.0
		velocity = Vector3.ZERO
		return
	velocity = to.normalized() * minf(PULL_SPEED, to.length() / maxf(delta, 0.001))


# Caught in a Vacuum Orb (Dec 28). The host says that we are, over and over while it lasts, and the orb on our own screen drags us: all in one go, along
# the floor, on top of what we do ourselves. (Before, each word of the host's flung us 24 m/s to a spot worked out from where it had last heard of us and
# stopped us dead, six times an orb: everybody saw a caught demon skip about, and one who ran, on a slow line, jumped back and forth between the two.)
const DRAG_STEER := 0.5      # of our own speed is left to run against it with (first guess: enough to get out near the rim, not near the middle)
const DRAG_LATE := 0.3       # s the host's next word may be late before the orb lets go (first guess)
var _drag_left := 0.0


func drag_in(seconds: float) -> void:
	if _drag_left <= 0.0:
		_let_go()
		_end_shove()
		clear_dash()
	_drag_left = seconds + DRAG_LATE


func _drag(delta: float) -> Vector3:
	if _drag_left <= 0.0:
		return Vector3.ZERO
	_drag_left -= delta
	return Vortex.drag_at(get_tree(), global_position) if _pull_time <= 0.0 and _shove == null else Vector3.ZERO   # (kicked, or knocked out of it like a real one)


# Something else moves us: an orb, a kick.
func _yanked() -> bool:
	return _pull_time > 0.0 or _drag_left > 0.0


# Called when the host (or practice game) yanks us somewhere.
# ---- Props that roll, tumble and get knocked over (Ted, Nov 27) ----
# As a prop, moving about without Shift or Ctrl: round things roll the way you go, riding up and down over their own lumps;
# things standing up slide, and rock as they do: a tall one goes over (tipping.gd). Lying on its side, something round rolls
# across its length and slides along it, and a box slides, as the real ones do (knock.gd). Shift (run) or Ctrl (slower) rights
# the prop, turns its front to you (_face_home) and keeps it upright while you move: it slides, a ball too. Ctrl also holds it
# where it would slide off (Dec 25). Get shoved hard enough and you go over, like the real prop would.
# Only the look turns: the body underneath is the same, so steps, curbs and stairs still work. The pose goes to
# everyone else with our position (net_game c_state), so they see the same. (Since Dec 14 the collision box does
# turn with the prop's facing, and goes up on edge with it when it squeezes through a gap: _fit_to_gaps.)
var _tumble := Basis()          # the prop's turn (about its middle), relative to its standing pose
var _tip_axis := Vector3.ZERO   # knocked over: turning about this axis...
var _tip_left := 0.0            # ...this much more
var _pose_lift := 0.0
var _last_pose_pos := Vector3.ZERO
var _tips: RefCounted           # tipping.gd's part in it: nobody has one who was no prop yet
var _tip: RefCounted:
	get:
		if _tips == null:
			_tips = Tipping.new()
		return _tips
static var _hulls := {}         # prop type -> some of its look's points (for what it rests on)


func controls_ok() -> bool:
	return not test_input.is_empty() or (input_enabled and not frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


# How the prop's look was built (one made smaller or bigger in Creative is a scaled node: "barrel@0.5"), and how it
# leans now, on top of that. (Ted, Dec 20: a shrunk barrel "pops back to full size again, but only on the player's
# screen": the lean used to be written over the look's own size. Other screens always added it on top.)
var _prop_built := Transform3D.IDENTITY
var _prop_pose_now := Transform3D.IDENTITY


func prop_pose() -> Transform3D:
	if possessed_type == "" or visual_root.get_child_count() == 0:
		return Transform3D.IDENTITY
	return _prop_pose_now


func is_tipped() -> bool:
	return _tumble.y.dot(Vector3.UP) < 0.7


# Shift or Ctrl held: the prop is righted, faces home and slides. (Not a painting still on its wall, by Ctrl.)
func _kept_upright() -> bool:
	if possessed_type == "" or not controls_ok():
		return false
	var run_held: bool = test_input.get("run", false) if not test_input.is_empty() else Input.is_action_pressed("run")
	return run_held or (sneaking and not hanging)


# Does it rock, go over, or slide off what it stands on (tipping.gd)? Not while something else has it, nor with Ctrl held.
func _tip_step(delta: float) -> void:
	if _prop_visual() == null or _shove != null or hanging or flying or sneaking or _fit_on or _tip_left > 0.0 or _yanked() or not _ladder.is_empty() \
			or _rocket_burn > 0.0 or _wet > _form_height * 0.5:
		if _tips != null:
			_tips.forget()
		return
	_tip.step(self, delta, _kept_upright(), _lies_as_left and _move_dir == Vector2.ZERO, _tumble, _ride_step)


func _prop_visual() -> Node3D:
	if possessed_type == "" or visual_root.get_child_count() == 0:
		return null
	var v := visual_root.get_child(visual_root.get_child_count() - 1) as Node3D
	return null if v.is_queued_for_deletion() else v


func _update_prop_pose(delta: float, steady: bool) -> void:
	var v := _prop_visual()
	var moved := global_position - _last_pose_pos - _ride_step
	_last_pose_pos = global_position
	if _drag_left > 0.0 and _move_dir == Vector2.ZERO:
		moved = Vector3(0.0, moved.y, 0.0)   # (an orb drags the real ones along as they stand: nothing rolls)
	if v == null:
		_tumble = Basis()
		_tip_left = 0.0
		return
	var h := PropLib.height(possessed_type)
	var centre := Vector3(0.0, h * 0.5, 0.0)
	if _shove != null:   # (as the real prop is now)
		var look: Array = _shove.look()
		_tumble = (Basis(Vector3.UP, -shown_yaw()) * (look[0] as Basis)).orthonormalized()
		_tip_left = 0.0
		_fit_turn = 0.0
		_pose_lift = look[1]
		_draw_prop_pose(v, centre)
		if _shove.over:
			var rests: bool = _shove.rests()
			var knocked: bool = _shove.knocked
			_end_shove(_shove.keep)
			_box_lies()
			if rests:
				_come_to_rest(knocked)
		return
	if _lies_as_left:   # (...and stays as it came to rest: the real one doesn't right itself either)
		if not steady and not _fit_on and _tip_left <= 0.0 and Vector2(moved.x, moved.z).length() <= 0.001:
			return
		_lies_as_left = false
		remove_meta("leans")
		_slim(false)
	_fit_turn = lerpf(_fit_turn, 0.0, minf(1.0, delta * 10.0))
	if _fit_on or _unfit_ease > 0.0:
		# squeezing through a gap on edge (its shape is turned too: _fit_to_gaps), or just back out and dropping flat
		_unfit_ease = maxf(_unfit_ease - delta, 0.0)
		_tip_left = 0.0
		_turn_to(_fit if _fit_on else Basis(), minf(1.0, delta * 10.0))
	elif steady and _room_to_stand():
		# right it, and keep it upright
		_tip_left = 0.0
		_turn_to(Basis(), minf(1.0, delta * 7.0))
	elif steady:
		_turn_to(settled(possessed_type, _tumble), minf(1.0, delta * 7.0))   # (no room: it slides as it lies)
	elif _tip_left > 0.0:
		var step := minf(_tip_left, delta * 5.0)
		_tumble = (Basis(_tip_axis, step) * _tumble).orthonormalized()
		_tip_left -= step
	elif _tip.busy() or _tip.just_fell:
		_tumble = _tip.pose()
	else:
		_tumble = goes_on(possessed_type, _tumble, moved, shown_yaw(), is_on_floor(), delta)
	_pose_lift = _tip.lifted(self, _tumble, h, _pose_lift, delta)
	if not steady:
		_box_lies()
	_draw_prop_pose(v, centre)


# How a prop that lies like `b` lies a step on, having gone `moved`: what is round rolls, and what stands still settles. (We, and our decoy.)
static func goes_on(type_name: String, b: Basis, moved: Vector3, yaw: float, on_floor: bool, delta: float) -> Basis:
	var flat := Vector3(moved.x, 0.0, moved.z)
	var dist := flat.length()
	var round: bool = Tipping.is_round(type_name)
	var tipped := b.y.y < 0.7
	var across := flat
	if not round and tipped:   # (across its length only)
		var along := (Basis(Vector3.UP, yaw) * Vector3(b.y.x, 0.0, b.y.z)).normalized()
		across = flat - along * flat.dot(along) if Tipping.is_tube(type_name) else Vector3.ZERO
	var rolled := across.length()
	if dist < 2.0 and rolled > 0.001 and (round or tipped):
		var local := Basis(Vector3.UP, -yaw) * (across / rolled)
		var axis := Vector3.UP.cross(Vector3(local.x, 0.0, local.z)).normalized()
		b = (Basis(axis, rolled / maxf(PropLib.half_width(type_name), 0.05)) * b).orthonormalized()
		return b if round else turned_to(b, settled(type_name, b), minf(1.0, delta * 7.0))
	if (dist <= 0.001 or not round) and on_floor:
		# (Ted, Nov 28: a barrel landed at an angle and stayed that way. Standing still, it comes to rest
		# the way the real thing would: upright, or flat on its side.)
		return turned_to(b, settled(type_name, b), minf(1.0, delta * 7.0))
	return b


# Our own box lies the way we do, as it does on every other screen (remote_player.set_pose), once there is room for it to.
func _box_lies() -> void:
	if _fit_on:
		return
	var to: Basis = PropLib.lying(_tumble) if is_tipped() and not Tipping.is_round(possessed_type) else Basis()
	if to.y.is_equal_approx(_fit.y) and (to.x.is_equal_approx(_fit.x) or Tipping.is_tube(possessed_type)):
		return
	if _pose_clear(Basis(Vector3.UP, shown_yaw()) * to, global_position):
		_fit = to


# Room for it to stand up here (a nudge aside does)? Its box stands at once; its look follows.
func _room_to_stand() -> bool:
	if _fit.is_equal_approx(Basis()):
		return true
	var up := Basis(Vector3.UP, shown_yaw())
	if not _pose_clear(up, global_position) and not _nudge_for(up):
		return false
	_fit = Basis()
	return true


# (all the way at the last: easing alone never quite gets there, and a disguise at rest is still)
func _turn_to(to: Basis, share: float) -> void:
	_tumble = turned_to(_tumble, to, share)


static func turned_to(b: Basis, to: Basis, share: float) -> Basis:
	b = b.slerp(to, share).orthonormalized()
	return to if b.x.distance_squared_to(to.x) + b.y.distance_squared_to(to.y) < 0.000004 else b


func _draw_prop_pose(v: Node3D, centre: Vector3) -> void:
	var turned := Basis(Vector3.UP, _fit_turn) * _tumble   # (_fit_turn: the look catching up with a turn to fit a gap)
	_prop_pose_now = Transform3D(turned, centre - turned * centre + Vector3.UP * _pose_lift)
	v.transform = _prop_pose_now * _prop_built


# Our disguise lies as `pose` (prop_pose) says, and has been pressed (E) that often: we're back in it after a crash.
func lie_as(pose: Transform3D, pressed: int) -> void:
	var v := _prop_visual()
	if v == null:
		return
	anim_presses = maxi(pressed, anim_presses)
	PropAnims.set_state(v, possessed_type, pressed)
	if not pose.is_finite() or pose.is_equal_approx(Transform3D.IDENTITY):
		return
	var centre := Vector3(0.0, PropLib.height(possessed_type) * 0.5, 0.0)
	_tumble = pose.basis.orthonormalized()
	_pose_lift = (pose.origin - centre + _tumble * centre).y
	_last_pose_pos = global_position
	_lies_as_left = true   # (it doesn't right itself till we move)
	_draw_prop_pose(v, centre)


# ---- Its front to you (Ted, Dec 20) ----
# "If I am a demon hidden as a gravestone, which has writing on one side, if I am knocked over and I press <shift>, it
# should both "right" me and then x/z-orient me... if I'm holding shift and moving forward with "w", with the writing
# towards my POV, if I then try to strafe with "a" or "d", while using the mouse to look in a different direction, the
# writing should be oriented with respect to which direction I am moving."
# Every prop has a front (PropLib.front). While Shift is held (which also rights you: _update_prop_pose):
#   moving           it swings round smoothly to face straight back from the way you are really going
#   standing still   as Shift goes down it swings round to face your own camera, and then stays put: the mouse, with
#                    Shift, turns you and your view together as it always has, so you can still point it any way you like
# Without Shift nothing here happens. Things that look the same all round are only righted. It is the prop's facing that
# turns, box and all, so everyone sees it (net_game c_state) as they see any other turn; it never swings into a wall.
const HOME_TURN := 9.0        # how briskly it swings round (a share of what's left a second...)
const HOME_FASTEST := 7.0     # ...but never faster than this, radians a second (first guesses)
const AT_REST := 0.0005       # m a step: a disguise standing still that is worked less far than this isn't moved at all
const HOME_MOVING := 0.7      # m/s: slower than this is standing still
const HOME_NUDGES := [0.02, 0.04, 0.08]   # m it steps aside for its corners as it turns beside a wall, a step (Dec 25: a mixer against one)...
const HOME_ASIDE := 0.5       # ...and no further than this for one turn
const HOME_BLOCKED := 0.12    # s with no room that way: it goes the other way round...
const HOME_REST := 0.3        # ...and with none that way either, it feels again after this long
var _home_left := 0.0         # standing: how far it still has to swing round to the camera
var _home_held := false
var _home_aside := 0.0        # how far it has stepped aside for this turn
var _home_blocked := 0.0
var _home_round := 0.0        # going the long way round: which way (1, -1; 0: the short way)
var _home_rest := 0.0


func _face_home(delta: float, held: bool, input_dir: Vector2) -> void:
	var fresh := held and not _home_held
	_home_held = held
	_home_rest = maxf(_home_rest - delta, 0.0)
	if fresh:
		_home_aside = 0.0
		_home_round = 0.0
		_home_blocked = 0.0
		_home_rest = 0.0
	if not held or possessed_type == "" or _prop_visual() == null:
		_home_left = 0.0
		return
	var front = PropLib.front(possessed_type)
	if front == null or _fit_on:   # (squeezing through a gap has its own way to turn: _fit_to_gaps)
		_home_left = 0.0
		return
	var going := Vector2(velocity.x, velocity.z)
	var left := 0.0
	if PropLib.aimed(possessed_type):   # (it shoots: it keeps facing where you look, whichever way it goes)
		_home_left = 0.0
		left = wrapf(rotation.y + pivot.rotation.y - float(front) - shown_yaw(), -PI, PI)
	elif input_dir != Vector2.ZERO and going.length() > HOME_MOVING:
		_home_left = 0.0
		left = wrapf(atan2(-going.x, -going.y) - float(front) - shown_yaw(), -PI, PI)
	else:
		if fresh:
			_home_left = wrapf(rotation.y + pivot.rotation.y - float(front) - shown_yaw(), -PI, PI)
		left = _home_left
	if absf(left) < 0.002:
		_home_left = 0.0
		_home_aside = 0.0
		_home_round = 0.0
		_home_blocked = 0.0
		return
	if _home_rest > 0.0 or (_stuck > 0.0 and _home_left == 0.0):   # (pushing into something: _fit_to_gaps turns it)
		return
	if _home_round != 0.0:
		if absf(left) < 0.3:
			_home_round = 0.0
		elif signf(left) != _home_round:
			left += TAU * _home_round
	var turn := clampf(left * minf(1.0, delta * HOME_TURN), -HOME_FASTEST * delta, HOME_FASTEST * delta)
	if absf(left) < 0.02:
		turn = left
	if not _turn_by(turn) and not _turn_by(turn * 0.35):
		_home_blocked += delta
		if _home_blocked > HOME_BLOCKED:
			_home_blocked = 0.0
			if _home_round == 0.0:   # (the other way round, then)
				_home_round = -signf(turn)
				_home_aside = 0.0
			else:
				_home_round = 0.0
				_home_aside = 0.0
				_home_rest = HOME_REST
	else:
		_home_blocked = 0.0


# Turn our facing by that much if there is room to, a small step aside for our corners included.
func _turn_by(turn: float) -> bool:
	var b := Basis(Vector3.UP, shown_yaw() + turn) * _fit
	if _turns_into(b):
		var from := global_position
		if _home_aside >= HOME_ASIDE or not _nudge_for(b):
			return false
		_home_aside += from.distance_to(global_position)
	visual_root.rotation.y = wrapf(visual_root.rotation.y + turn, -PI, PI)
	if _home_left != 0.0:
		_home_left -= turn
	return true


# Would our box, turned like `b` right here, be in something, and further than it is as it stands now? (Until Dec 28 whoever touched anything
# at all, if only by a hair, turned as if nothing were there: a gravestone swung 12 cm into a box beside it, and that threw it into a wall.)
const TURN_DEEP := [0.0, 0.01, 0.03, 0.06, 0.1, 0.2]   # m (first guesses)

func _turns_into(b: Basis) -> bool:
	if _pose_clear(b, global_position):
		return false
	return _turns_deeper(b, true) or _turns_deeper(b, false)   # (walls by themselves: lying in a loose crate is no leave to turn into one)


func _turns_deeper(b: Basis, walls_only: bool) -> bool:
	var now := Basis(Vector3.UP, shown_yaw()) * _fit
	for deep: float in TURN_DEEP:
		if _pose_clear(now, global_position, deep, walls_only):
			return not _pose_clear(b, global_position, deep, walls_only)
	return false   # (deep in it already: any way out will do)


# Our box can't be turned like `b` right here, but a few cm aside it can? Then there we go: as we stand now we get there
# without touching anything (so never through a wall or a prop), and there it is clear.
func _nudge_for(b: Basis) -> bool:
	var now := Basis(Vector3.UP, shown_yaw()) * _fit
	var by := 0.0 if _pose_clear(now, global_position) else TURN_DEEP[1]   # (what it is in already wouldn't stop it: _slides)
	if by > 0.0 and not _pose_clear(now, global_position, by):
		return false
	for d: float in HOME_NUDGES:
		for k in 16:
			var move := Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0)) * d
			if _pose_clear(b, global_position + move) and _slides(now, move, by):
				global_position += move
				return true
	return false


# Does our box, turned like `b`, get along `move` without running into anything? (At its foot: _ahead would step over a lip.)
func _slides(b: Basis, move: Vector3, slim := 0.0) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape_node.shape if slim <= 0.0 else Unstick._slimmer(shape_node.shape, slim)
	q.collision_mask = collision_mask
	q.exclude = _not_us()
	q.motion = move
	q.transform = Transform3D(b, global_position + Vector3.UP * (PropLib.half_tall(possessed_type, b) + FIT_LIFT))
	var r := get_world_3d().direct_space_state.cast_motion(q)
	return r.size() > 0 and r[0] >= 0.999


# The nearest way a prop leaning like `b` can lie at rest. A ball rests any way up. A barrel (round, but not a
# ball) stands if it leans less than the angle at which it would topple, else lies on its side. A box rests
# on whichever face is nearest the ground.
static func settled(type_name: String, b: Basis) -> Basis:
	return PropLib.rest_basis(type_name, b)


func hull() -> PackedVector3Array:
	return hull_of(possessed_type, _prop_visual(), _prop_built)


static func hull_of(type_name: String, v: Node3D, built: Transform3D) -> PackedVector3Array:
	if _hulls.has(type_name):
		return _hulls[type_name]
	var pts := PackedVector3Array()
	for c in v.find_children("*", "MeshInstance3D", true, false):   # (at the size it is, not the size it was modelled)
		var mi: MeshInstance3D = c
		if mi.mesh == null or not mi.visible:
			continue
		# (as it was built, not as it is just now: a ball that happened to be up in the air, bouncing, the first time this was asked
		# lay up to its own height in the ground from then on, till the game was closed. Dec 26)
		var xf: Transform3D = mi.get_meta("rest", mi.transform)
		var up := mi.get_parent() as Node3D
		while up != null and up != v:
			xf = (up.get_meta("rest", up.transform) as Transform3D) * xf
			up = up.get_parent() as Node3D
		xf = built * xf
		for s in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var stride := maxi(1, verts.size() / 120)
			for i in range(0, verts.size(), stride):
				pts.append(xf * verts[i])
	if pts.is_empty():
		var hw := PropLib.half_width(type_name)
		var hh := PropLib.height(type_name)
		for x in [-hw, hw]:
			for y in [0.0, hh]:
				for z in [-hw, hw]:
					pts.append(Vector3(x, y, z))
	_hulls[type_name] = pts
	return pts


# Shoved (a bump, a kick, a swing, a blast): as a prop, go over if it's hard enough to tip the real one
# (knock.gd's rule: tall, narrow things go over easily). Round things just roll off.
func shoved(push: Vector3) -> void:
	if possessed_type == "" or _prop_visual() == null:
		return
	var flat := Vector3(push.x, 0.0, push.z)
	var slide := flat.length()
	if slide < 0.05 or is_tipped() or _tip_left > 0.0 or PropLib.TYPES.get(possessed_type, {}).get("round", false):
		return
	var speed := sqrt(2.0 * 8.0 * slide)   # (knock.gd FRICTION: how fast it must have been going to slide that far)
	var tip_speed := clampf(3.0 * (PropLib.half_width(possessed_type) * 2.0) / PropLib.height(possessed_type), 0.9, 6.0)
	if speed < tip_speed:
		return
	var local := visual_root.global_transform.basis.inverse() * flat.normalized()
	_tip_axis = Vector3.UP.cross(Vector3(local.x, 0.0, local.z)).normalized()
	_tip_left = PI * 0.5


# ---- Squeezing a disguise through a gap (Ted, Dec 14: a ring of keys "maintained exactly its same shape and
# orientation the entire time" and couldn't get out of a doorway or an open window) ----
# The collision box used to stay square to the body whatever way the prop was drawn facing, and never turned. Now it
# turns with the prop's facing, and pushing into something that stops you makes the prop look for a way through:
# turned toward the gap, up on one edge (a ring of keys, a low table), shuffled a little sideways to line up, the
# way you'd work the real thing through. Every new way it lies is tried with its real box first (it must be clear
# where it is, and get further along than now), so a disguise only gets through where the prop itself would fit.
# It drops back to lying its own way as soon as that fits again. The pose goes out in c_state like any tumble, and
# other screens turn its box the same way (remote_player.set_pose). Numbers are first guesses.
const FIT_STUCK := 0.1        # s pushing into something and hardly moving before it tries another way
const FIT_SLOW := 1.0         # ("hardly moving": under this many m/s)
const FIT_EVERY := 0.12       # s between tries while still stuck
const FIT_AHEAD := 0.6        # m ahead a way must be clear for (the further the better)
const FIT_GAIN := 0.2         # ...and it must get at least this share of that further than now
const FIT_TALL := 1.25        # it only goes up on edge if it then stands no taller than this (or its own height)
const FIT_SHUFFLE := 2.5      # m/s of a sideways shuffle to line up with a gap...
const FIT_SHIFTS := [0.12, -0.12, 0.25, -0.25]   # ...of these lengths
const FIT_KEEP := 0.4         # s on edge at least before it drops back
const FIT_GIVE_UP := 0.35     # s before feeling round again when there was no way through (a plain wall)
var _fit := Basis()           # how its box is tipped (one of FIT_TIPS), relative to its facing
var _fit_on := false
var _fit_turn := 0.0          # the look catching up with a sudden turn (only the look; the box turned at once)
var _fit_shift := Vector3.ZERO
var _fit_try := 0.0
var _fit_hold := 0.0
var _unfit_ease := 0.0
var _stuck := 0.0
static var FIT_TIPS: Array[Basis] = [Basis(), Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.BACK, PI * 0.5)]


# The collision box follows the prop: its facing (visual_root) and its tip, standing on its lowest point.
func _sync_shape() -> void:
	if possessed_type == "":
		return
	var b := Basis(Vector3.UP, visual_root.rotation.y) * _fit
	var xf := Transform3D(b, Vector3.UP * (PropLib.half_tall(possessed_type, b) - _slim_by))
	if not shape_node.transform.is_equal_approx(xf):
		shape_node.transform = xf


# Pushing and getting nowhere (Dec 20): the moving keys held for STRUGGLE_FOR s, give or take a pause, with next to no
# movement to show for it. Being moved out of a nook takes this (unstick.gd): somebody sitting still as a prop in one,
# however tight, is hiding, not stuck.
const STRUGGLE_FOR := 1.0
const WRIGGLE_FOR := 0.3   # s of it, and a body held fast in a notch comes loose (unstick.gd wriggle; first guess)
const WRIGGLE_TRIES := 3    # times without a way out, and it isn't looked for again till we have moved WRIGGLE_FROM m (first guesses: Dec 26)
const WRIGGLE_FROM := 0.01  # m
const STRUGGLE_REST := 3.0
var _struggled := 0.0
var _struggle_rest := 0.0
var _no_way := 0            # how often there was none, and...
var _no_way_at := Vector3.ZERO


func trying_to_get_out() -> bool:
	return _struggled >= STRUGGLE_FOR


# ...and this very moment, not in a pause. (Counting how long somebody has been at it goes by this: `_struggled` lasts
# STRUGGLE_REST s after the keys are let go, and a demon who gave a nook one push and then sat still is hiding.)
func pushing_now() -> bool:
	return _struggled >= STRUGGLE_FOR and _struggle_rest <= 0.0


func _note_struggle(delta: float, moved: Vector3) -> void:
	if (global_position - moved).distance_to(_ended_at) > PUT_ELSEWHERE:
		_clear_at.clear()   # (we didn't walk here: no way back out that way)
	_ended_at = global_position
	if _move_dir == Vector2.ZERO or frozen:
		_struggle_rest += delta
		if _struggle_rest > STRUGGLE_REST:
			_struggled = 0.0
		return
	_struggle_rest = 0.0
	if moved.length() < (0.6 if brushing <= 0.0 else 0.05) * delta:   # (under 0.6 m/s; pushing through a big bush is slow, not stuck, as long as it goes at all)
		_struggled = minf(_struggled + delta, STRUGGLE_FOR + 1.0)
		if _struggled < WRIGGLE_FOR or _no_way_at.distance_to(global_position) > WRIGGLE_FROM:
			_no_way = 0
		if _struggled >= WRIGGLE_FOR and _no_way < WRIGGLE_TRIES and _shove == null and _ladder.is_empty() and Engine.get_physics_frames() % 6 == 0:
			var way := move_basis() * Vector3(_move_dir.x, 0.0, _move_dir.y)
			var by := Unstick.wriggle(self, shape_node, way, _clear_at)
			if by == Vector3.ZERO and Unstick.held(self, shape_node, way):
				_no_way += 1
				_no_way_at = global_position
			global_position += by
			_ended_at = global_position
	else:
		_struggled = maxf(_struggled - delta * 2.0, 0.0)
		_note_clear()


# Where we last stood clear of everything, every CLEAR_EVERY m of the last metre: the way back out of a notch (unstick.gd wriggle).
const CLEAR_EVERY := 0.1     # m (first guess)
const PUT_ELSEWHERE := 0.5   # m between the end of one step and the start of the next: a portal, a start, a taking over
var _clear_at: Array[Vector3] = []
var _ended_at := Vector3.ZERO


func _note_clear() -> void:
	if (_clear_at.is_empty() or _clear_at[-1].distance_to(global_position) > CLEAR_EVERY) and Unstick.touches_nothing(self, shape_node, Unstick.HAIR):
		_clear_at.append(global_position)
		if _clear_at.size() > 10:
			_clear_at.remove_at(0)


# Pushing through a bush (brush.gd, Ted, Dec 20): whatever moves us, a run, a dash, a leap or flying, gets us
# that much less far this step. The speed itself is kept (_physics_step gives it back after the move), so you come out
# the other side running. Landing on top of a thick one you sink into it. Returns what the speed was multiplied by.
var brushing := 0.0   # how much of our speed plants are taking just now (eased, so a big bush isn't a wall)
var _rustle: AudioStreamPlayer
var _rustle_left := 0.0


func _push_through(delta: float) -> float:
	var here := 0.0
	var free := _pull_time <= 0.0 and _shove == null and _ladder.is_empty()   # (a shove has its own way through: knock.gd)
	if free and shape_node.shape != null:
		here = Brush.loss_at(get_world_3d().direct_space_state, shape_node.shape, shape_node.global_transform)
	brushing = here if Vector2(velocity.x, velocity.z).length() > 10.0 else move_toward(brushing, here, delta * 6.0)   # (a dash is through it before it could ease in)
	var wading: float = (1.0 - (DeepWater.loss(_wet, _form_height) if free else 0.0)) * (1.0 - _mired(free, delta))
	velocity.x *= wading
	velocity.z *= wading
	if brushing <= 0.0:
		return wading
	velocity.x *= 1.0 - brushing
	velocity.z *= 1.0 - brushing
	if brushing > Brush.THICK and not _stomping:
		velocity.y = maxf(velocity.y, -Brush.SINK)
	# our own rustle, for our own ears only: nobody else's game is told, so it can't give a hidden demon away
	_rustle_left -= delta * Vector2(velocity.x, velocity.z).length()
	if _rustle_left <= 0.0 and brushing > 0.1:
		_rustle_left = 0.9
		if _rustle == null:
			_rustle = AudioStreamPlayer.new()
			_rustle.stream = Brush.rustle_sound()
			_rustle.bus = Sfx.BUS
			add_child(_rustle)
		_rustle.volume_db = linear_to_db(clampf(brushing, 0.15, 0.7))
		_rustle.pitch_scale = 1.25 - brushing * 0.5 + 0.15 * sin(global_position.x * 7.0 + global_position.z * 5.0)
		_rustle.play()
	return (1.0 - brushing) * wading


# Lava, for an angel, and holy water, for a demon (slow_ground.gd): the share of our speed it takes just now.
var mired := 0.0
var _mired_left := 0.0
var _mired_by := 0.0

func _mired(free: bool, delta: float) -> float:
	var by: float = SlowGround.takes(get_world_3d().direct_space_state, role, global_position, [get_rid()]) if free and not flying else 0.0
	_mired_left = SlowGround.AFTER if by > 0.0 else (maxf(_mired_left - delta, 0.0) if free and not flying else 0.0)
	_mired_by = by if by > 0.0 else _mired_by
	mired = move_toward(mired, _mired_by if _mired_left > 0.0 else 0.0, delta * SlowGround.EASE)
	return mired


# Water you wade in (water_deep.gd, Dec 24). You sink to its bed and walk there, slower. Hold Jump and you swim up, and float
# with your head out for as long as you hold it; press it again up there, or standing where your head is out, and you leap as
# high as somebody standing on that water. Nobody drowns, and nobody is ever stuck in it.
var _wet := 0.0               # how deep our feet are under water
var _out_of_water := false    # leaping out of it: Jump, still held, doesn't hold us back


func _swim(delta: float, up: bool, on_floor: bool) -> void:
	_out_of_water = _out_of_water and velocity.y > 0.0
	if _out_of_water or _stomping:
		return
	if up:
		var to: float = clampf((_wet - DeepWater.floats_at(_form_height)) * 6.0, -DeepWater.SINK, DeepWater.SWIM_UP)
		if not on_floor or to > 0.0:   # (off the bed too)
			velocity.y = move_toward(velocity.y, to, 45.0 * delta)
	elif velocity.y < -DeepWater.SINK:
		velocity.y = move_toward(velocity.y, -DeepWater.SINK, 160.0 * delta)   # (a long fall ends softly)
	_fall_speed = minf(_fall_speed, DeepWater.SINK)


# May we leap from here? Standing with our head out, or floating.
func _wet_jump(on_floor: bool) -> bool:
	var floats: float = DeepWater.floats_at(_form_height)
	if _wet > floats + 0.3:
		return false   # (too deep: Jump swims up)
	return on_floor or (_wet > floats * 0.7 and velocity.y < DeepWater.SWIM_UP + 0.1 and not _out_of_water)


# Round things that graze an edge: now and then the engine takes it that they are deep in it, and frees them up to 1.4 m in one step, the wrong
# way, through a wall too (Dec 30: cups and barrels at a garden wall, one go in ten; the host then put them back). Nothing was in us where we
# were, so there was nothing to free us from: back there, and the step again in a shape it gets right. What we do stand in still lets us out.
const FREED := 0.15        # m further in one step than we were going (first guess)
const CLEAR_BY := 0.02     # m: less than that in us is only touching us
const SIDES := 24          # of what stands in for a round thing
static var _stand_ins := {}   # [how wide, how high] -> that shape

func _thrown_aside(rests: Vector3, going: Vector3, delta: float) -> bool:
	var by := global_position - rests
	var most := (going.length() + get_platform_velocity().length()) * delta + FREED
	if by.length() <= most or shape_node.shape == null or shape_node.disabled:
		return false
	if by.y < 0.0 and Vector2(by.x, by.z).length() <= most and -by.y <= most + floor_snap_length:
		return false   # (down onto the floor, a stair or a slope)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = Unstick._slimmer(shape_node.shape, CLEAR_BY)
	q.transform = shape_node.global_transform.translated(-by)
	q.collision_mask = collision_mask
	q.exclude = _not_in_way()
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _step_again(rests: Vector3, going: Vector3, delta: float) -> void:
	var own := shape_node.shape
	global_position = rests
	velocity = going
	shape_node.shape = _stand_in(own)
	move_and_slide()
	shape_node.shape = own
	if _thrown_aside(rests, going, delta):
		global_position = rests
		velocity = going


static func _stand_in(shape: Shape3D) -> Shape3D:
	if not shape is CylinderShape3D:
		return Unstick._slimmer(shape, CLEAR_BY * 0.5)
	var key := [shape.radius, shape.height]
	if not _stand_ins.has(key):
		var points := PackedVector3Array()
		var out: float = shape.radius / cos(PI / SIDES)
		for i in SIDES:
			for up: float in [-0.5, 0.5]:
				points.append(Vector3(cos(TAU * i / SIDES) * out, shape.height * up, sin(TAU * i / SIDES) * out))
		var many := ConvexPolygonShape3D.new()
		many.points = points
		_stand_ins[key] = many
	return _stand_ins[key]


# Something that moves has got into us while a wall holds us up (goods riding on behind us, a crate shoved our way, somebody walking into
# us): the engine works a body out of whatever is deepest in it first, and that took us into the wall, 5 to 30 mm a step (Dec 28: a crate
# at a belt's hatch it is too wide for). Then they go through us, till they are clear of us (_unpin), and we do
# the step again without them. True: there was something like that.
# What stands still is as solid as ever, whoever put us in it, and so is what we push away from us; the real prop and somebody disguised
# as it go by the same rule (Dec 29).
const PRESSED := 0.01      # m it must be in us, or it only stands beside us (first guess)
const WATCHED := 1.0       # m round us that we look for what moves: more than anything goes in a step, so it is seen coming (first guess)
const JUST_MOVED := 1.0    # s it must have lain still to count as standing there: we may only meet the wall some steps later (first guess)
var _near := {}            # the box of each thing near us -> [how it lay when it set out, how it last lay, s it has lain so]
var _fixed_near: Array[RID] = []   # ...and what else is there (the map): looked up once a second, as a big mesh takes the engine up to 1 ms

func _pressed_into_a_wall(rests: Vector3, delta: float) -> bool:
	if shape_node.shape == null or shape_node.disabled:
		return false
	var moving := _what_moves(delta)
	if moving.is_empty():
		return false
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape_node.shape
	q.transform = shape_node.global_transform.translated(Unstick.HAIR * 2.0)   # (not the floor)
	q.collision_mask = 1
	q.exclude = _not_in_way()
	if not space.intersect_shape(q, 16).any(func(hit: Dictionary) -> bool: return Rides.ConveyorBelt.is_wall(hit["collider"])):
		return false
	q.shape = Unstick._slimmer(shape_node.shape, PRESSED)
	q.transform.origin += rests - global_position
	var found := false
	for hit in space.intersect_shape(q, 16):
		var it: Object = hit["collider"]
		if moving.has(it) and not _pinned_by.has(it) and _came_in(it, moving[it], q):
			add_collision_exception_with(it)
			_pinned_by[it] = true
			found = true
	return found


# The props and people near us that aren't where they last stood still: each with how it got from there to where it is.
# (By their boxes: somebody disguised who goes over turns that, not themselves.)
func _what_moves(delta: float) -> Dictionary:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = Unstick._slimmer(shape_node.shape, -WATCHED)
	q.transform = shape_node.global_transform
	q.collision_mask = 1
	if Engine.get_physics_frames() % 60 == 0:
		_fixed_near.clear()
	q.exclude = _not_us() + _fixed_near
	var were := _near
	var moving := {}
	_near = {}
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 64):
		var it: Object = hit["collider"]
		if not it is PhysicsBody3D or (_looks_like(it) == "" and not _is_someone(it)):
			_fixed_near.append(hit["rid"])
			continue
		var box: Node3D = it.shape_owner_get_owner(it.shape_find_owner(hit["shape"]))
		var lies := box.global_transform
		var was: Array = were.get(box, [lies, lies, 0.0])   # (seen for the first time: as far as we know it stands still)
		if _lies_off(was[1], lies):
			was = [was[0], lies, 0.0]
		elif was[2] > JUST_MOVED:
			was = [was[1], was[1], was[2]]
		else:
			was = [was[0], was[1], was[2] + delta]
		_near[box] = was
		if _lies_off(was[0], lies):
			moving[it] = lies * (was[0] as Transform3D).affine_inverse()
	return moving


static func _lies_off(a: Transform3D, b: Transform3D) -> bool:
	return maxf(a.origin.distance_to(b.origin), maxf(a.basis.x.distance_to(b.basis.x), a.basis.y.distance_to(b.basis.y))) > PRESSED


# Is it further in us (`us`: our box where we were) than if it still lay where it set out? (It hasn't come into us if we shoved it off.)
func _came_in(it: Object, by: Transform3D, us: PhysicsShapeQueryParameters3D) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	q.exclude = us.exclude + _fixed_near
	var is_in := func(at: Transform3D) -> bool:
		q.transform = at
		return get_world_3d().direct_space_state.intersect_shape(q, 16).any(func(hit: Dictionary) -> bool: return hit["collider"] == it)
	for deep: float in TURN_DEEP:
		q.shape = Unstick._slimmer(shape_node.shape, deep)
		if not is_in.call(by * us.transform):
			return is_in.call(us.transform)
	return false


# The engine ends a step on the floor by feeling for it `floor_snap_length` further down. Pressed against a side that may be all that finds the floor,
# and now and then, by chance of where we are, that sweep goes straight through the floor under us, ends up in it, and calls that standing: 10 cm into
# the ground for a step (1.3 if it slid once more after that), and out in the next. Beside anything (Dec 29: the taxi's back corner). Only the way
# there is felt wrong, never where we end up: so ask how deep in we are, and come straight up out of it. Our decoy too (minion.gd).
const SUNK := 0.002   # m: less is how anybody stands

static func out_of_floor(who: CharacterBody3D, rests: Vector3) -> void:
	if not who.is_on_floor() or who.global_position.y > rests.y - SUNK:
		return
	var ask := PhysicsTestMotionParameters3D.new()
	ask.from = who.global_transform
	ask.margin = who.safe_margin
	ask.recovery_as_collision = true
	ask.max_collisions = 6
	var got := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(who.get_rid(), ask, got):
		return
	var deep := 0.0
	for i in got.get_collision_count():
		var n := got.get_collision_normal(i)
		if n.y > cos(who.floor_max_angle):   # (a floor. It has come most of the way out by itself: that, and what is left; straight up, on a slope too)
			deep = maxf(deep, (got.get_travel().dot(n) + got.get_collision_depth(i)) / n.y)
	if deep > who.safe_margin + SUNK:
		who.global_position.y += minf(deep, who.floor_snap_length)


# Did this step's move press us down into the floor we stood on? (Somebody who only went down a slope or a step lies on it, not in it.)
static func pressed_down(who: CharacterBody3D, rests: Vector3) -> bool:
	if who.global_position.y < rests.y - 0.01:
		for i in who.get_slide_collision_count():
			var c := who.get_slide_collision(i)
			for k in c.get_collision_count() if c.get_depth() > 0.01 else 0:   # (the floor may come after what presses us)
				if c.get_normal(k).y > 0.7:
					return true
	return false


func _fit_to_gaps(delta: float, moved: Vector3) -> void:
	if possessed_type == "" or _prop_visual() == null or not is_inside_tree():
		_stuck = 0.0
		return
	if _fit_shift != Vector3.ZERO:
		var step := _fit_shift.limit_length(FIT_SHUFFLE * delta)
		_fit_shift -= step
		if move_and_collide(step) != null:
			_fit_shift = Vector3.ZERO
	_fit_try = maxf(_fit_try - delta, 0.0)
	_fit_hold = maxf(_fit_hold - delta, 0.0)
	# (the keys held, not the speed: in the air a wall takes all of it every frame and it builds back up slowly)
	var push := move_basis() * Vector3(_move_dir.x, 0.0, _move_dir.y)
	push.y = 0.0
	var got := Vector3(moved.x, 0.0, moved.z).length()
	var against := false   # (pushing into one of the walls we touch: wedged in a doorway it's two at once)
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		against = against or (absf(n.y) < 0.7 and push.normalized().dot(n) < -0.2)
	if push.length() > 0.3 and against and got < FIT_SLOW * delta:
		_stuck += delta
	else:
		_stuck = 0.0
	if _stuck >= FIT_STUCK and _fit_try <= 0.0:
		_fit_try = FIT_EVERY if _try_fit(push.normalized()) else FIT_GIVE_UP   # (a plain wall: don't keep feeling round it)
	elif _fit_on and _fit_hold <= 0.0 and _stuck <= 0.0:
		# lying its own way fits again (and isn't stopped straight away where we're going): drop back flat
		var home := Basis(Vector3.UP, rotation.y + visual_root.rotation.y)
		var going := Vector3(moved.x, 0.0, moved.z)
		if _pose_clear(home, global_position) and (going.length() < 0.001 or _ahead(home, global_position, going.normalized() * 0.4) >= 0.999):
			_fit_on = false
			_fit = Basis()
			_unfit_ease = 0.5


func _try_fit(dir: Vector3) -> bool:
	var pos := global_position
	var yaw0 := rotation.y + visual_root.rotation.y
	var now := _ahead(Basis(Vector3.UP, yaw0) * _fit, pos, dir * FIT_AHEAD)
	if now >= 0.999:
		return false
	var along := atan2(-dir.z, dir.x)   # (the yaw that lines its own x up with the way we're going)
	var yaws := [yaw0]
	for k in [1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6]:
		yaws.append(yaw0 + k * PI / 12.0)
	yaws.append(along)
	yaws.append(along + PI * 0.5)
	var tall_max := maxf(PropLib.height(possessed_type), FIT_TALL)
	var found := []   # [score, how far, yaw, tip]
	var down := not _fit_on and not _fit.is_equal_approx(Basis())   # (on its side already: only turned about)
	for tip: Basis in [_fit] if down else FIT_TIPS:
		if not down and PropLib.half_tall(possessed_type, tip) * 2.0 > tall_max + 0.001:
			continue
		for y: float in yaws:
			var b := Basis(Vector3.UP, y) * tip
			if not _pose_clear(b, pos):
				continue
			var a := _ahead(b, pos, dir * FIT_AHEAD)
			var cost := 0.08 * absf(wrapf(y - yaw0, -PI * 0.5, PI * 0.5)) / (PI * 0.5) + (0.0 if tip.is_equal_approx(_fit) else 0.06)
			found.append([a - cost, a, y, tip])
	if found.is_empty():
		return false
	found.sort_custom(func(p, q): return p[0] > q[0])
	var best: Array = found[0]
	var shift := Vector3.ZERO
	if best[1] < 0.999:
		# nothing gets straight through from here: shuffle sideways a little to line up with the gap
		var side := dir.cross(Vector3.UP).normalized()
		for f: Array in found.slice(0, 4):
			var b := Basis(Vector3.UP, f[2]) * (f[3] as Basis)
			for s: float in FIT_SHIFTS:
				var to := pos + side * s
				if _ahead(b, pos, side * s) < 0.999 or not _pose_clear(b, to):
					continue
				var a := _ahead(b, to, dir * FIT_AHEAD)
				var score: float = a - (float(f[1]) - float(f[0])) - 0.1 * absf(s)   # (its own turn's cost, and the shuffle's)
				if a > best[1] + 0.05 and score > best[0]:
					best = [score, a, f[2], f[3]]
					shift = side * s
	if best[1] < now + FIT_GAIN:
		return false
	var turn := wrapf(float(best[2]) - yaw0, -PI, PI)
	visual_root.rotation.y = wrapf(float(best[2]) - rotation.y, -PI, PI)
	_fit_turn -= turn   # (the look swings round to it instead of jumping)
	var tip: Basis = best[3]
	if not tip.is_equal_approx(_fit):
		_fit_hold = FIT_KEEP
	_fit = tip
	_fit_on = not down and not tip.is_equal_approx(Basis())
	_fit_shift = shift
	_sync_shape()
	return true


# Would our box, turned like `b` (world), be clear of everything solid standing at `at`? (Other players and the prop
# we possess don't count, as in _fits.) `slim`: m all round that may be in something all the same.
func _pose_clear(b: Basis, at: Vector3, slim := 0.0, walls_only := false) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape_node.shape if slim <= 0.0 else Unstick._slimmer(shape_node.shape, slim)
	q.transform = Transform3D(b, at + Vector3.UP * (PropLib.half_tall(possessed_type, b) + FIT_LIFT))
	q.collision_mask = collision_mask
	q.exclude = _not_us()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16 if walls_only else 8):
		var c: Object = hit.get("collider")
		if c is CharacterBody3D or not c is PhysicsBody3D or (walls_only and not Rides.ConveyorBelt.is_wall(c)):
			continue
		if possessed_index >= 0 and c.get_meta("prop_index", -1) == possessed_index:
			continue
		return false
	return true


# How much of `motion` our box, turned like `b`, gets along from `at` before it hits something (0..1). Tried at
# the foot and half a step up (a threshold or a lip is what the step-up is for), whichever goes further.
func _ahead(b: Basis, at: Vector3, motion: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape_node.shape
	q.collision_mask = collision_mask
	q.exclude = _not_us()
	q.motion = motion
	var best := 0.0
	for lift: float in [FIT_LIFT, STEP_HEIGHT * 0.5]:
		q.transform = Transform3D(b, at + Vector3.UP * (PropLib.half_tall(possessed_type, b) + lift))
		var r := get_world_3d().direct_space_state.cast_motion(q)
		if r.size() > 0:
			best = maxf(best, r[0])
		if best >= 0.999:
			break
	return best


func pull_to(target: Vector3, seconds := 1.0) -> void:
	_let_go()
	_end_shove()
	_pull_target = target
	_pull_time = seconds
	clear_dash()


# ---- Ledge grab (angels) ----
# In the air, pushing into a wall whose top edge your hands could reach: grab it
# and pull yourself up onto it.
const LEDGE_REACH := 0.55       # how far above your head your hands reach
const MANTLE_TIME := 0.35
const MANTLE_SLIM := 0.6        # share of the body's width that must have room on the ledge
var _mantle_time := 0.0
var _mantle_total := MANTLE_TIME
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO


func _try_ledge_grab() -> void:
	var wall_n := get_wall_normal()
	wall_n.y = 0.0
	if wall_n.length() < 0.5:
		return
	wall_n = wall_n.normalized()
	var push := move_basis() * Vector3(_move_dir.x, 0.0, _move_dir.y)
	var reach := LEDGE_REACH
	if _dash_grab > 0.0:
		# (Ted, Nov 28: "I would like to be able to dash to the top of buildings, even if it requires a little
		# good placement and pulling yourself the rest of the way up". A dash that ends against a wall catches
		# a roof edge from much further down, and needs no keys held: it was going that way already.)
		reach = DASH_LEDGE_REACH
		if push.length() < 0.1:
			push = Vector3(_dash_dir.x, 0.0, _dash_dir.z)
	if push.length() < 0.1 or push.normalized().dot(-wall_n) < 0.4:
		return   # not pushing toward the wall
	var feet := global_position
	var h := Bodies.height_for(body_role())
	var space := get_world_3d().direct_space_state
	# Feel for the top of the wall, just past its face, from hand height down to the waist.
	var over := feet - wall_n * 0.45
	var q := PhysicsRayQueryParameters3D.create(over + Vector3.UP * (h + reach), over + Vector3.UP * (h * 0.45), 1 | CloudStep.feels(role))
	q.exclude = _not_us()
	var top := space.intersect_ray(q)
	if top.is_empty() or top["normal"].y < 0.7:
		return
	var land: Vector3 = top["position"]
	if land.y - feet.y < 0.4:
		return   # that's just a step
	# Room to stand up there?
	var room := PhysicsRayQueryParameters3D.create(land + Vector3.UP * 0.05, land + Vector3.UP * (h + 0.1), 1 | CloudStep.feels(role))
	room.exclude = _not_us()
	if not space.intersect_ray(room).is_empty():
		return
	# The way up and over must be open (Ted, Dec 6: a flying dash pulled him through the chapel's roof, and through a
	# wall into an upstairs room). The feel for a ledge reaches past the wall's face, which through a wall is the room
	# behind it: its floor looked like a ledge, and the pull-up (which goes through anything) took him there. So:
	# nothing over our head on the way up, and nothing between us and the ledge at its height (a wall that carries
	# on upward, a roof).
	var climb := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * (h * 0.9), Vector3(feet.x, land.y + h * 0.9, feet.z), 1 | CloudStep.feels(role))
	climb.exclude = _not_us()
	var across := PhysicsRayQueryParameters3D.create(Vector3(feet.x, land.y + 0.25, feet.z), land + Vector3.UP * 0.25, collision_mask)   # (our body goes this way: a net stops it too)
	across.exclude = _not_us()
	if not space.intersect_ray(climb).is_empty() or not space.intersect_ray(across).is_empty():
		return
	# ...and the body itself must have room where it lands (Dec 20: "My brother was able to clip right through the
	# corner"). A timber or a course of stone standing out of a wall a hand's width is a ledge by all the lines above,
	# with the wall itself right behind it: the pull-up ended in the wall, and the way out of that was the far side.
	# (A slim body: on a sloping roof the full one always touches. Only angels climb, which is why Ted, a demon, couldn't)
	var to := land + Vector3.UP * 0.05 - wall_n * 0.15
	var slim := CapsuleShape3D.new()
	slim.radius = _body_radius() * MANTLE_SLIM
	slim.height = h - 0.1
	if not _fits(slim, h, false, to):
		return
	# ...and all the way up there, from the head they have now to where it is once they stand (Dec 30: the line up went through the crack
	# between a roof and its gutter, or began above what was over somebody ducked, and the pull-up took them through the eaves)
	var thin := CapsuleShape3D.new()   # (a slim one stops at every sill under a roof)
	thin.radius = 0.1
	thin.height = _form_height - 0.1
	var rise := PhysicsShapeQueryParameters3D.new()
	rise.shape = thin
	rise.transform.origin = feet + Vector3.UP * (_form_height * 0.5)
	rise.motion = Vector3.UP * (to.y + h - feet.y - _form_height)
	rise.collision_mask = 1 | CloudStep.feels(role)
	rise.exclude = _not_us()
	if space.cast_motion(rise)[0] < 1.0:
		return
	clear_dash()
	_dash_grab = 0.0
	_mantle_from = feet
	_mantle_to = to
	_mantle_total = MANTLE_TIME * clampf((land.y - feet.y) / 1.3, 1.0, 2.4)   # (a long pull-up takes longer)
	_mantle_time = _mantle_total
	velocity = Vector3.ZERO


func _mantle_step(delta: float) -> void:
	_mantle_time -= delta
	var t := 1.0 - clampf(_mantle_time / _mantle_total, 0.0, 1.0)
	# Up first, then over the edge. (Onto a ladder from its top: over the edge first, then down.)
	var up := clampf(t / 0.65, 0.0, 1.0)
	var over := clampf((t - 0.45) / 0.55, 0.0, 1.0)
	if _mantle_down:
		over = clampf(t / 0.55, 0.0, 1.0)
		up = clampf((t - 0.3) / 0.7, 0.0, 1.0)
	var p := _mantle_from
	p.y = lerpf(_mantle_from.y, _mantle_to.y, up)
	p.x = lerpf(_mantle_from.x, _mantle_to.x, over)
	p.z = lerpf(_mantle_from.z, _mantle_to.z, over)
	global_position = p
	velocity = Vector3.ZERO


# ---- Ladders (Ted, Dec 6 note 12) ----
# Walk into a ladder (or jump at it, facing it) and you're on it. Forward climbs up the way you face, back goes
# down, jump held climbs up, sneak slides down; sideways moves along the rungs and off the edge. At the top you
# step off onto whatever it leads to (or hang on the top rung if there's nothing); at the bottom you step off onto
# the ground. From the top, walking off the edge out over it puts you on it. Angels and demons in their own form
# climb; a disguised demon can't. Ladders are found by their markers (ladders.gd, group "ladder").
const CLIMB_SPEED := 2.6     # m/s up or down the rungs (first guess)
const SLIDE_SPEED := 5.5     # sliding down, sneak held
var _ladder := {}            # the ladder we're on: Ladders.geo() plus "s" (how far up its line our feet are) and "lat"
var _ladder_cool := 0.0      # just let go: not straight back on
var _mount_geo := {}         # coming down onto a ladder from its top: where we'll be once over the edge
var _mantle_down := false
static var _ladders_gd: GDScript


static func _ladders() -> GDScript:
	if _ladders_gd == null:
		_ladders_gd = load("res://scripts/ladders.gd")
	return _ladders_gd


func is_climbing() -> bool:
	return not _ladder.is_empty()


func _may_climb() -> bool:
	return (role == "angel" or possessed_type == "") and not flying and not frozen and not _yanked() \
			and _dash_time <= 0.0 and _mantle_time <= 0.0 and not _stomping


func _let_go() -> void:
	if not _ladder.is_empty():
		_ladder_cool = 0.35
	_ladder = {}
	_mount_geo = {}


func _body_radius() -> float:
	if shape_node and shape_node.shape is CapsuleShape3D:
		return (shape_node.shape as CapsuleShape3D).radius
	return Bodies.BODY_RADIUS * Bodies.scale_for(body_role())


func _try_ladder(input_dir: Vector2, jump_pressed: bool) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var found := tree.get_nodes_in_group("ladder")
	if found.is_empty():
		return
	var feet := global_position
	var wish := move_basis() * Vector3(input_dir.x, 0.0, input_dir.y)
	wish.y = 0.0
	var look := -camera.global_transform.basis.z
	look.y = 0.0
	look = look.normalized()
	var r := _body_radius()
	for m in found:
		if not m is Node3D or (m as Node3D).global_position.distance_to(feet) > 14.0:
			continue
		var g: Dictionary = _ladders().geo(m)
		var a: Vector3 = g["a"]
		if a.y < 0.3:
			continue
		var span: float = g["len"]
		var s := (feet.y - (g["base"] as Vector3).y) / a.y
		var off: Vector3 = feet - ((g["base"] as Vector3) + a * s)
		off.y = 0.0
		for face: float in ([1.0, -1.0] if g["two"] else [1.0]):
			var n: Vector3 = (g["n"] as Vector3) * face
			var lat := off.dot((g["right"] as Vector3) * face)
			var dn := off.dot(n)
			if absf(lat) > float(g["half_w"]) + 0.12:
				continue
			if s > -0.4 and s < span - 0.3 and dn > -0.05 and dn < float(g["stand"]) + r + 0.4:
				# from below or alongside: walking into it, or jumping at it while facing it
				if wish.dot(-n) > 0.5 or (jump_pressed and look.dot(-n) > 0.3 and dn < float(g["stand"]) + r + 0.25):
					_grab(g, face, maxf(s, 0.0), lat)
					return
			elif s > span - 0.45 and s < span + 0.7 and dn < 0.3 and dn > -1.3 and is_on_floor() and wish.dot(n) > 0.5:
				# from its top: walking out over it
				if _mount_from_top(g, face, lat):
					return


func _faced(g: Dictionary, face: float) -> Dictionary:
	var out := g.duplicate()
	out["n"] = (g["n"] as Vector3) * face
	out["right"] = (g["right"] as Vector3) * face
	return out


func _grab(g: Dictionary, face: float, s: float, lat: float) -> void:
	_ladder = _faced(g, face)
	_ladder["s"] = s
	_ladder["lat"] = lat
	clear_dash()
	velocity = Vector3.ZERO
	_leaping = false
	_fall_speed = 0.0
	_jump_buffer = 0.0


func _mount_from_top(g: Dictionary, face: float, lat: float) -> bool:
	var f := _faced(g, face)
	var s := maxf(float(f["len"]) - 0.55, 0.0)
	lat = clampf(lat, -float(f["half_w"]) * 0.5, float(f["half_w"]) * 0.5)
	var to: Vector3 = (f["base"] as Vector3) + (f["a"] as Vector3) * s + (f["n"] as Vector3) * (float(f["stand"]) + _body_radius()) + (f["right"] as Vector3) * lat
	var room := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 0.1, to + Vector3.UP * Bodies.height_for(body_role()), 1)
	room.exclude = _not_us()
	if not get_world_3d().direct_space_state.intersect_ray(room).is_empty():
		return false
	f["s"] = s
	f["lat"] = lat
	_mount_geo = f
	clear_dash()
	_mantle_from = global_position
	_mantle_to = to
	_mantle_down = true
	_mantle_total = 0.45
	_mantle_time = _mantle_total
	velocity = Vector3.ZERO
	return true


func _climb_step(delta: float, input_dir: Vector2, up_held: bool, down_held: bool) -> void:
	var g := _ladder
	if not is_instance_valid(g.get("node")):
		_let_go()
		return
	var a: Vector3 = g["a"]
	var n: Vector3 = g["n"]
	var right: Vector3 = g["right"]
	var span: float = g["len"]
	var wish := move_basis() * Vector3(input_dir.x, 0.0, input_dir.y)
	wish.y = 0.0
	var into := wish.dot(-n)
	var climb := 0.0 if absf(into) < 0.25 else clampf(into / 0.7, -1.0, 1.0)
	if up_held:
		climb = 1.0
	var speed := CLIMB_SPEED * climb
	if down_held and not up_held:
		speed = -SLIDE_SPEED
	var side := wish.dot(right)
	var s: float = float(g["s"]) + speed * delta
	var lat: float = g["lat"]
	lat = lat + side * 1.4 * delta if absf(side) > 0.3 else move_toward(lat, 0.0, 0.6 * delta)
	if absf(lat) > float(g["half_w"]) + 0.15:
		_let_go()   # (stepped off the side)
		return
	if s <= 0.0 and speed < 0.0:
		_let_go()   # (down at the bottom: on our feet)
		return
	if s >= span and speed > 0.0:
		var above := _ladder_above(g)
		if not above.is_empty():
			s -= span
			above["s"] = s
			above["lat"] = lat
			_ladder = above
			g = above
			a = g["a"]
			n = g["n"]
			right = g["right"]
			span = g["len"]
		elif _step_off_top(g):
			return
	s = clampf(s, 0.0, span)
	g["s"] = s
	g["lat"] = lat
	var target: Vector3 = (g["base"] as Vector3) + a * s + n * (float(g["stand"]) + _body_radius()) + right * lat
	if target.distance_to(global_position) > 1.6:
		_let_go()   # (moved away from it: teleported, corrected, shoved)
		return
	velocity = ((target - global_position) / maxf(delta, 0.001)).limit_length(9.0)
	_fall_speed = 0.0
	_coyote = 0.0
	_momentum = Vector2.ZERO
	_leap_peak = global_position.y


# A ladder stacked on the one we're on (its foot where this one's top is), climbed from the same side.
func _ladder_above(g: Dictionary) -> Dictionary:
	for m in get_tree().get_nodes_in_group("ladder"):
		if m == g["node"] or not m is Node3D:
			continue
		var g2: Dictionary = _ladders().geo(m)
		if (g2["base"] as Vector3).distance_to(g["top"]) < 0.35 and (g2["n"] as Vector3).dot(g["n"]) > 0.5:
			return g2
	return {}


# At the top: somewhere to stand just behind it (a roof, a wall top, a loft, the stepladder's cap)? Pull up onto it.
func _step_off_top(g: Dictionary) -> bool:
	var h := Bodies.height_for(body_role())
	var space := get_world_3d().direct_space_state
	var top: Vector3 = g["top"]
	for d: float in g["exits"]:
		var p: Vector3 = top - (g["n"] as Vector3) * d
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 0.9, 1)
		q.exclude = _not_us()
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
			continue
		var land: Vector3 = hit["position"]
		if land.y < top.y - 0.8 or land.y > top.y + 0.95:
			continue
		var room := PhysicsRayQueryParameters3D.create(land + Vector3.UP * 0.05, land + Vector3.UP * (h + 0.05), 1)
		room.exclude = _not_us()
		if not space.intersect_ray(room).is_empty():
			continue
		_let_go()
		_mantle_from = global_position
		_mantle_to = land + Vector3.UP * 0.05
		_mantle_down = false
		_mantle_total = MANTLE_TIME * clampf((land.y + 0.05 - global_position.y) / 1.0 + 0.8, 1.0, 1.8)
		_mantle_time = _mantle_total
		velocity = Vector3.ZERO
		return true
	return false


# ---- Doors (Ted, Dec 6 note 9) ----
# E works the door you're aiming at, or else the nearest one in reach. A disguised demon whose prop has an E action
# of its own only works a door it aims at (otherwise E is the prop's). Offline it just swings; online the host says.
var door_hint := ""          # for the HUD: "open the door" (what E would do to the one in reach) / ""
var _door_hint_left := 0.0


func _door_target() -> Node:
	var tree := get_tree()
	if tree == null or tree.get_nodes_in_group("door").is_empty():
		return null
	var hit := _aim_ray(spring.spring_length + DoorLeaf.REACH + 0.6)
	var aim_pt = hit["position"] if not hit.is_empty() else null
	var aim_col = hit["collider"] if not hit.is_empty() else null
	var h := PropLib.height(possessed_type) if possessed_type != "" else Bodies.height_for(body_role())
	var chest := global_position + Vector3.UP * h * 0.6
	var only_aimed := possessed_type != "" and PropAnims.can_animate(possessed_type)
	return DoorLeaf.pick(tree, chest, aim_pt, aim_col, only_aimed)


func try_door() -> bool:
	var door := _door_target()
	if door == null:
		return false
	if net_mode == "" and door.has_method("worked"):
		door.worked(global_position)   # (a gate that swings either way: away from us)
	elif net_mode == "":
		door.toggle()
	else:
		door_pressed.emit(door.key())
	return true


func _door_hint() -> String:
	if not controls_ok():
		return ""
	var door := _door_target()
	if door == null:
		return ""
	return door.hint()


# A bouncy flung us upward. (Returns whether it took: frozen players don't bounce.)
func bounce(up_speed: float) -> bool:
	if frozen:
		return false
	if _by_itself and _shove != null:
		_stop_bouncing()
	_hopping = false
	velocity.y = up_speed
	_let_go()
	_fall_speed = 0.0
	_leaping = false
	_stomping = false
	_mantle_time = 0.0
	clear_dash()
	bounced.emit()
	return true


signal bounced


# The decider moved us (Teleport).
const ANSWER_IN := 3.0     # s: the answer to what we asked for comes within that (first guess)

func teleport_to(pos: Vector3) -> void:
	global_position = pos + Vector3.UP * TeleportSpot.LIFT
	velocity = Vector3.ZERO
	clear_dash()
	_mantle_time = 0.0
	_let_go()
	# (Room was looked for as our prop faced then. Online the answer takes a moment: turned since to where it has none, the prop is
	# turned back. The view stays, as in look().)
	if possessed_type != "" and Time.get_ticks_msec() / 1000.0 - _asked[1] < ANSWER_IN and not _pose_clear(Basis(Vector3.UP, shown_yaw()) * _fit, global_position) \
			and _pose_clear(Basis(Vector3.UP, _asked[0]) * _fit, global_position):
		visual_root.rotation.y = wrapf(_asked[0] - rotation.y, -PI, PI)
		_sync_shape()


# What has to have room where a Teleport puts us: our own body (standing, though we may be crouched), or our prop as it lies and faces.
func lands_as() -> Array:
	return Bodies.solid(body_role()) if possessed_type == "" else TeleportSpot.disguise(possessed_type, shown_yaw(), _fit)


func is_mantling() -> bool:
	return _mantle_time > 0.0


func is_dashing() -> bool:
	return _dash_time > 0.0


# Sideways speed still left over from a dash.
func dash_momentum() -> float:
	return _momentum.length()


# Q (slot 0), and right mouse (angels) or F (demons) for slot 1.
# Only the parts that must feel instant happen here (dashing, leaping);
# everything else is decided by the host / practice game via skill_used.
func use_skill(slot: int) -> bool:
	var id: String = loadout[role][slot]
	if id == "" or frozen or stunned > 0.0 or skill_cd.get(id, 0.0) > 0.0 or Skills.SKILLS[id].get("hold", false):
		return false
	if aim_forfeit():
		return false
	if role == "demon" and skill_lock > 0.0:
		return false
	if hatred < Skills.hatred_cost(id) and role == "demon":
		return false
	var origin := camera.global_position
	var dir := -camera.global_transform.basis.z
	var point := Vector3.ZERO
	var index := -1
	match id:
		"teleport":
			# Where to: the spot under the crosshair, or as far as allowed that way.
			var spot := _aim_ray(150.0)
			var aimed: Vector3 = spot["position"] - dir * 0.5 if not spot.is_empty() else origin + dir * 150.0
			var reach := Vector3(aimed.x - global_position.x, 0.0, aimed.z - global_position.z).limit_length(Skills.teleport_range())
			point = Vector3(global_position.x + reach.x, aimed.y if reach.length() < Skills.teleport_range() - 0.01 else 20.0, global_position.z + reach.z)
			if teleport_dest.is_valid():
				point = teleport_dest.call(global_position, point)   # (the very spot: the host puts us there too)
				if point == Vector3.INF:
					no_landing.emit()
					return false   # (it would go nowhere: no Hatred, no cooldown)
			_asked = [shown_yaw(), Time.get_ticks_msec() / 1000.0]
			hatred -= Skills.hatred_cost(id)
		"minion":
			if is_instance_valid(minion):
				return false            # one at a time; holding the key steers it
			# It appears wherever you're aiming (up to 30 m away), no puff, no sound.
			var spot := _aim_ray(Skills.MINION_RANGE)
			point = spot["position"] - dir * 0.3 if not spot.is_empty() else origin + dir * Skills.MINION_RANGE
			# In our own body it's a copy of us; disguised, it's some prop from this map.
			index = -1
			if possessed_type != "" and pick_minion_form.is_valid():
				index = PropLib.type_names().find(pick_minion_form.call())
			if minion_spot.is_valid():
				point = minion_spot.call(global_position, point, index, shown_yaw())   # (the very spot, as for a Teleport)
				if point == Vector3.INF:
					no_minion_room.emit()
					return false
			dir = Vector3.FORWARD.rotated(Vector3.UP, shown_yaw())   # (it faces as we do: the host has it turned just so from the start)
			hatred -= Skills.hatred_cost(id)
		"possess":
			if not is_instance_valid(_hover_prop) or not _hover_prop.has_meta("prop_index"):
				return false
			if _hover_prop.get_meta("no_possess", false) or PropLib.through_floor(str(_hover_prop.get_meta("prop_type", ""))):
				cant_possess.emit()   # (Cakie under the floor can be copied, never possessed: that would put you under the map)
				return false
			index = _hover_prop.get_meta("prop_index")
			point = _hover_prop.global_position
		"dash":
			if _stomping or _pull_time > 0.0:
				return false
			# Any direction: where you're looking (up and down too), or the way the
			# movement keys point relative to that - back to dash backwards, and so on.
			var aim := camera.global_transform.basis
			var want := aim * Vector3(_move_dir.x, 0.0, _move_dir.y)
			_dash_dir = want.normalized() if want.length() > 0.1 else dir
			_dash_time = tuning["dash_time"]
			_dash_grab = DASH_GRAB_TIME
			if _rig:
				# (fist out at the burst's peak, Ted, Dec 7: "a solid punch to occur during the peak of the dash")
				if _rig.has_method("dash_punch") and _rig.anim != null and _rig.anim.has_animation(DASH_ANIMS[0]):
					_rig.dash_punch(tuning["dash_time"], true)
				else:
					_rig.play_first(DASH_ANIMS, tuning["dash_time"] + 0.2)
			_momentum = Vector2.ZERO
			_leaping = false
			_fall_speed = 0.0
			dir = _dash_dir
			point = global_position + _dash_dir * tuning["dash_speed"] * Skills.dash_speed_mult() * tuning["dash_time"]
		"vacuum":
			point = origin + dir
		"leap":
			# Holy Leap's key: only works in the air (its jumps are just your ordinary jump, much higher).
			# Cloud Stomp: slam straight down from right where you are; the stomp lands in _physics_process.
			if is_on_floor() or _stomping or _pull_time > 0.0:
				return false
			_stomping = true
			point = Vector3(global_position.x, _leap_peak, global_position.z)
		"hover":
			# Wing and a Prayer: up we go, and for a while we stay there (_physics_process).
			if _stomping or _pull_time > 0.0 or _mantle_time > 0.0 or _wet > 0.0 or _shove != null or not _ladder.is_empty() or hover_left > 0.0:
				return false
			clear_dash()
			velocity.y = maxf(velocity.y, Skills.hover_launch(gravity * tuning["gravity_scale"] * GameRules.f("gravity")))
			hover_left = Skills.hover_time()
			_coyote = 0.0
			_jump_buffer = 0.0
			point = global_position
		"chains":
			origin = pivot.global_position     # (on the crosshair's line in both views, as for the Hatred Neutralizer)
			if _rig:
				_rig.play_action("Throw", 0.45)
		"kick":
			origin = pivot.global_position     # reach is measured from us, not the camera
			Effects.swing(get_parent(), origin - Vector3.UP * 0.8, dir)
		"neutralize":
			# Hatred Neutralizer (Dec 14): the pulse goes down the crosshair line from our own head (the pivot is on
			# that line in both views), and it costs us: a few seconds exhausted, no blessing stamina, no throwing.
			origin = pivot.global_position
			exhausted = Skills.exhaust_time()
			if exhausted > 0.0:
				throw_stamina = 0.0
		"hound":
			# Hound Out of Hell: our own body, and down on all fours with it.
			if hound_left > 0.0 or frozen or _wet > 0.0 or hanging or not _ladder.is_empty():
				return false
			if possessed_type != "":
				unpossess()
				if possessed_type != "":
					return false   # (no room to turn back in)
			hound_left = Skills.hound_time()
			point = global_position
			hatred -= Skills.hatred_cost(id)
		"guise":
			# Skin Swap: the host picks the angel (put_on).
			if guise_left > 0.0 or _wet > 0.0 or hanging or not _ladder.is_empty():
				return false
			if possessed_type != "":
				unpossess()
				if possessed_type != "":
					return false
			if not _make_room(Bodies.make_shape("angel"), Bodies.height_for("angel")):
				no_room.emit()
				return false
			point = global_position
			hatred -= Skills.hatred_cost(id)
		"fire", "fear", "pour", "powder":
			hatred -= Skills.hatred_cost(id)
	if id != "guise" and guise_left > 0.0:
		take_off_guise()   # (a demon's trick shows what we are: net_game.gd _skill_allowed)
	skill_cd[id] = Skills.cooldown(id)
	skill_used.emit(id, origin, dir, point, index)
	return true


func melee() -> bool:
	if melee_cd > 0.0 or frozen or role != "angel" or aim_forfeit():
		return false
	melee_cd = Skills.MELEE_COOLDOWN
	var origin := pivot.global_position   # on the crosshair line in both views, at our own head
	var dir := -camera.global_transform.basis.z
	Effects.swing(get_parent(), origin - Vector3.UP * 0.3, dir)
	melee_used.emit(origin, dir)
	return true


# A prop marked Fixed in place stays where it is, even in mid-air, so a demon who takes one over does too, or it would
# give them away (Ted, Dec 21: "Hang until it moves"). Nothing holds it up or pulls it down until they walk, jump or
# fly, or something throws them; from then on they fall and move like any disguise. Keys already held as they took it
# over (you may well have flown up to it) count only once they've been let go. The host allows it (main.hangs_at).
var hanging := false
var _hang_at := Vector3.ZERO
var _hang_walk := false   # the walking keys have been let go since
var _hang_fly := false    # ...and the flying key
var _stood_at := Vector3.INF   # where the prop we took over last stood (whatever it is: _physics_step), or a shove left us beside a slant


var _cam_glide: Tween     # the camera on its way into a prop just possessed


# The host / practice game approved a possession: we ARE that prop now, exactly
# where it stood. No puff: possessing is meant to be sneaky.
func become_possessed(type_name: String, pos: Vector3, yaw: float, index: int) -> void:
	possessed_index = index
	possessed_type = type_name
	var cam_from := pivot.global_position
	global_position = pos
	_stood_at = pos
	velocity = Vector3.ZERO
	_apply_form()
	if PropLib.is_fixed(type_name):
		hanging = true
		_hang_at = pos
		_hang_walk = false
		_hang_fly = false
		_jump_buffer = 0.0
		clear_dash()
		_ride_on = _ride_at(pos + Vector3.UP * 0.2, 0.5)
	# Keep looking where we were looking; only the prop keeps its own facing.
	visual_root.rotation.y = wrapf(yaw - rotation.y, -PI, PI)
	_sync_shape()
	_lies_as_left = true   # (the real one stood there, whatever held it: it stays till we move)
	_last_pose_pos = pos
	var on := _ride_at(pos + Vector3.UP * 0.2, 0.5)
	if not on.is_empty():   # (and rides on without a pause)
		_ride_on = on
		_ride_seat = {}
		_ride_left = pos
		# (from when the real one was put there, not from now: our new look took a while, a cm of deck for every picture)
		path_t = Rides.host_now()
		if path_t - on[0].put_at < 0.5:
			path_t = on[0].put_at
	else:
		_find_stone()
	for p in get_tree().get_nodes_in_group("prop"):   # (what lay on it lies on us now)
		if p is PhysicsBody3D:
			passed_by(p)
	# And glide the camera over to the new prop instead of jumping there. (Not through a wall or a ceiling.)
	var cam_to := pivot.position
	var way := PhysicsRayQueryParameters3D.create(cam_from, pivot.global_position, 1, _not_us())
	var between := get_world_3d().direct_space_state.intersect_ray(way) if is_inside_tree() and cam_from.distance_to(way.to) > 0.01 else {}
	if not between.is_empty() and not _is_thing(between["collider"]):
		form_changed.emit()
		return
	pivot.global_position = cam_from
	_cam_glide = create_tween()
	_cam_glide.tween_property(pivot, "position", cam_to, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	form_changed.emit()


var prop_ride := PropRiding.new(self)   # the prop whose back we are on, if any

# ---- Power-ups we're holding ----
var powerups := {}            # kind -> seconds left
var sense_alarm := false      # Cherub Sense: the host says a demon is close to us
signal powerup_taken(kind)


func apply_powerup(kind: String, seconds := -1.0) -> void:
	if kind == "vanish":
		vanish_time = PowerUps.vanish_time()
	if kind == "quick_skills":
		skill_cd.clear()   # all your skills ready right now, so none of the power-up is wasted on a cooldown
	powerups[kind] = PowerUps.duration(kind) if seconds < 0.0 else maxf(seconds, powerup_left(kind))
	powerup_taken.emit(kind)


# Running into things shoves them (Ted, Nov 18: "everything in the game can collide"). A loose prop, or a
# demon disguised as one: both get shoved the same way, so a prop that won't budge never gives a demon away.
const BUMP_MIN := 1.5        # m/s into it before it counts (just leaning on something does nothing)
const BUMP_SHARE := 0.8      # share of that speed passed on as a shove (first guess)
var _bump_ready := {}        # thing -> time it can be bumped again


func _check_bumps(before: Vector3) -> void:
	if _own_way():
		push_gates(self, before, _bump_ready)
	for it: Node in run_into(self, before, _bump_ready):
		for box in it.get_children():
			if _near.has(box):   # (it sets out from here, by our own shove: _pressed_into_a_wall)
				_near[box] = [box.global_transform, box.global_transform, 0.0]


# A gate that swings away from whoever walks into it (Dec 23): us, or our decoy (Dec 27: it stood before a shut one).
static func push_gates(who: CharacterBody3D, before: Vector3, ready: Dictionary, decoy := false) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in who.get_slide_collision_count():
		var thing := who.get_slide_collision(i).get_collider()
		var n := who.get_slide_collision(i).get_normal()
		if thing == null or not _in_the_way(who, n) or not thing.is_in_group(SwingGate.LEAF):
			continue
		if t >= ready.get(thing, 0.0) and -Vector3(before.x, 0.0, before.z).dot(Vector3(n.x, 0.0, n.z).normalized()) >= SwingGate.LEAN:
			ready[thing] = t + SwingGate.TELL
			thing.get_parent().leaned(who.global_position, true, decoy)


# (floors and ceilings don't count: but what is too steep to walk up is no floor. An angel's round foot meets a fiddle on
# the ground at just such a slant, and it stopped them dead: Dec 26)
static func _in_the_way(who: CharacterBody3D, n: Vector3) -> bool:
	return n.y >= -0.5 and n.y <= cos(who.floor_max_angle) + 0.001


# What somebody has run into in this step, going at `before`, they shove: we, or our decoy (minion.gd. Dec 26: things stood like rocks in its way).
# Returns what that was.
static func run_into(who: CharacterBody3D, before: Vector3, ready: Dictionary) -> Array:
	var shoved := []
	var t := Time.get_ticks_msec() / 1000.0
	for i in who.get_slide_collision_count():
		var thing := who.get_slide_collision(i).get_collider()
		var n := who.get_slide_collision(i).get_normal()
		if thing == null or not _in_the_way(who, n):
			continue
		if not (thing.is_in_group("prop") and thing.has_meta("prop_index")) and not _in_disguise(thing):
			continue
		var into := -Vector3(before.x, 0.0, before.z).dot(Vector3(n.x, 0.0, n.z).normalized())
		if into < BUMP_MIN or t < ready.get(thing, 0.0):
			continue
		ready[thing] = t + 0.35
		shoved.append(thing)
		who.emit_signal(&"bumped", thing, -Vector3(n.x, 0.0, n.z).normalized() * into * BUMP_SHARE)
	if ready.size() > 40:
		ready.clear()
	return shoved


static func _in_disguise(thing: Object) -> bool:
	return ["form", "prop_type", "possessed_type"].any(func(field: String) -> bool: return str(thing.get(field)) not in ["", "<null>"])   # (the last: us, to our decoy)


# A loose prop, or somebody who looks like one: whatever goes for the one goes for the other.
static func _loose(thing: Object) -> bool:
	return thing is Node and ((thing as Node).is_in_group("prop") or _in_disguise(thing))


# Jump as if the key was just pressed (bots).
func queue_jump() -> void:
	_jump_buffer = tuning["jump_buffer"]


# Holy Leap picked: every ordinary jump is higher and easier to steer.
func _is_leaper() -> bool:
	return role == "angel" and "leap" in loadout["angel"]


# A demon's Fear caught us: panic for a few seconds.
# Holy Word struck us out of the sky: slammed down, can't fly again until we land, frozen stiff for a moment.
var stunned := 0.0
var outfits := {}                 # "angel"/"demon" -> outfit (characters.gd), set by main from the wardrobe
var _rig: Node3D                  # our body's animation player (character_rig.gd), in body form
var _on_ice := false
var _step_lift := 0.0             # how far below its spot our body still shows after a step up (catching up)
var _step_ahead := Vector3.ZERO   # and how far behind it, level: a step up sets us a little further on than we'd have run
var _pivot_base := 0.0
const STEP_CATCH_UP := 14.0       # of what is left, a second: how fast we catch up with a step (never slower than 3 m/s; first guess)
const STEP_AHEAD_BACK := 1.5      # m/s (first guess)
const STEP_HEIGHT := 0.5          # walk straight up stairs, curbs and ledges this high (structures only; first guess)
const LOW_THING := 0.3            # ...and over a loose thing (a prop, or a demon who looks like one) no higher than this (first guess)
const SEAM_LIFT := 0.03           # ...and over a seam a hair proud of the floor (two pieces a mm or two apart)
var _slip_cooldown := 0.0
const ICE_GRIP := 0.12            # ice: this much of the normal grip (first guess)
const ICE_STOP := 0.65            # ...and only this much of that for stopping or turning (Nov 24: slipperier; first guess)
const ICE_SLIP_SPEED := 6.0       # turning back on yourself faster than this on ice: you slip and fall
const ICE_FALL_TIME := 0.9        # ...and lie there this long
var _struck_down := false


# Walking into a stair, curb or low ledge (Ted, Nov 20): if it's part of the map (not a prop or a
# player) and there's room on top, step up onto it instead of stopping.
# Something loose is pushed along (_check_bumps), and stepped over if it lies low: a fiddle jammed in a doorway kept everybody
# out (Dec 26). Props and disguises alike: a disguise used to be stepped onto and the real one not, and that told them apart.
func _try_step_up(wanted: Vector3, delta: float) -> void:
	var ran := global_position + Vector3(wanted.x, 0.0, wanted.z) * delta
	var rise := step_onto(self, wanted, delta)
	if rise <= 0.0:
		return
	_step_ahead = (_step_ahead + Vector3(ran.x - global_position.x, 0.0, ran.z - global_position.z)).limit_length(0.25)
	_step_lift = maxf(_step_lift - rise, -STEP_HEIGHT)
	_cam_y += rise   # (the view comes up with our body as it is drawn: it doesn't trail this step a second time)


# How far up that took them: us, or our decoy (minion.gd. Dec 27: it hopped at every curb, and right over a pressure plate).
static func step_onto(who: CharacterBody3D, wanted: Vector3, delta: float) -> float:
	var blocker = null
	var into := Vector3.ZERO   # level, into what is in the way
	var under := []            # what we stand on
	for i in who.get_slide_collision_count():
		var c := who.get_slide_collision(i)
		# (anything too steep to walk up counts: bevelled edges like the city roofs' rims meet the
		# capsule's round bottom at a slant, not straight on, and used to block you for good)
		# (the limit itself, no slack under it: a draped ground piece's shoulder slopes 50.3 degrees, which was a wall to
		# move_and_slide and no step to us. A curb 10 cm high stopped everybody dead: Dec 24)
		if c.get_normal().y < cos(who.floor_max_angle) + 0.001:
			blocker = c.get_collider()
			into = -Vector3(c.get_normal().x, 0.0, c.get_normal().z).normalized()
		else:
			under.append(c.get_collider())
	if blocker == null or not _loose(blocker) and not blocker is StaticBody3D or (blocker as Node).has_meta("no_step"):
		return 0.0   # players still block us, and a hedge has to be jumped (ground_block.gd HEDGE_STEP)
	if (blocker as Node).has_meta("no_foothold") and not blocker in under:
		return 0.0   # (a car's bumper, a hydrant's foot: run round it; on top of it you walk about as ever. models.gd)
	var flat := Vector3(wanted.x, 0.0, wanted.z)
	var ahead := flat.normalized() * maxf(flat.length() * delta, 0.2)
	var xf := who.global_transform
	var lift := STEP_HEIGHT
	var roof := KinematicCollision3D.new()
	if who.test_move(xf, Vector3.UP * STEP_HEIGHT, roof):   # (something low overhead, a window's open leaf: as far up as there is room)
		lift = roof.get_travel().y - 0.02
		if lift < 0.05:
			return 0.0   # no headroom
	var up_xf := xf.translated(Vector3.UP * lift)
	var wall := KinematicCollision3D.new()
	var along := who.test_move(up_xf, ahead, wall)
	if along:   # (pressed against a wall beside the step: up it along the wall; Dec 24, a curb under a window)
		var beside := Vector3(wall.get_normal().x, 0.0, wall.get_normal().z)
		ahead = ahead.slide(beside.normalized()) if beside.length() > 0.001 else Vector3.ZERO   # (held from above or below: no way along it)
		if ahead.length() < 0.05 or who.test_move(up_xf, ahead):
			return 0.0   # still blocked up there: too tall to step onto
	var over := up_xf.translated(ahead)
	var land := KinematicCollision3D.new()
	if not who.test_move(over, Vector3.DOWN * (lift + 0.05), land):
		return 0.0   # nothing to stand on
	if Vector2(land.get_travel().x, land.get_travel().z).length() > FREED:
		return 0.0   # (straight down is all it should go: _thrown_aside)
	if land.get_normal().y < 0.7:
		# the round bottom may have caught the edge itself: look for flat ground further in instead
		if not _flat_up_there(who, over.origin, into):
			return 0.0   # nothing flat to stand on
	var dest := over.origin + land.get_travel()
	var rise := dest.y - who.global_position.y
	if rise > LOW_THING and _loose(land.get_collider()):
		return 0.0   # (too high to step onto)
	if rise < 0.02:
		# (Dec 20, Ted: a disco ball rolled one way along Muffy's Town's road but not back. Two road pieces set a mm
		# or two apart in height: a disguise's flat-bottomed box or cylinder catches the higher one's edge, and that
		# is far too small a step to climb. If a few cm up is clear going on, it's a seam: lift over it.)
		if not along and rise > -0.005 and not who.test_move(xf, Vector3.UP * SEAM_LIFT) and not who.test_move(xf.translated(Vector3.UP * SEAM_LIFT), ahead):
			who.global_position.y += SEAM_LIFT
			who.velocity.x = wanted.x
			who.velocity.z = wanted.z
		return 0.0
	who.global_position = dest
	who.velocity.x = wanted.x
	who.velocity.z = wanted.z
	return rise


# Pressed at a slant against a flat side, the engine now and then stops us dead instead of letting us slide along it, for one step or
# for good: one in which it feels the wall and not the floor is taken back whole, and our speed with it (floor_block_on_wall).
# That was the other half of the jitter along cars (Dec 26). Then we go along the side by ourselves.
func _slide_on(pushed: Vector3, rests: Vector3, delta: float) -> void:
	var flat := Vector3(pushed.x, 0.0, pushed.z)
	if Vector2(global_position.x - rests.x, global_position.z - rests.z).length() > flat.length() * delta * 0.05:
		return
	var n := Vector3(get_wall_normal().x, 0.0, get_wall_normal().z).normalized()
	if n == Vector3.ZERO or flat.normalized().dot(-n) > cos(wall_min_slide_angle):
		return   # (straight at it: that does stop us)
	var on := flat.slide(n)
	var step := on * delta + n * 0.002
	var hit := move_and_collide(step, true)
	if hit != null and hit.get_travel().length() < step.length() * 0.5:
		return   # (a corner)
	var was := global_position
	move_and_collide(step)
	if _thrown_aside(was, on, delta):
		global_position = was
	velocity.x = on.x
	velocity.z = on.z


# Is there flat ground over the edge our round bottom caught? Higher than where we stand: a look straight down alone (until
# Dec 26) also found the old floor beside a bolt, a bumper or a lamp's foot, so they were "climbed" and slid off again up to
# 20 times a second (Dec 26: "awful jitter ... when we run around them").
static func _flat_up_there(who: CharacterBody3D, from: Vector3, into: Vector3) -> bool:
	var not_them: Array[RID] = [who.get_rid()]
	if who.has_method("_not_us"):
		not_them = who._not_us()
	for far: float in [0.0, 0.12, 0.24, 0.36]:
		var at := from + into * far
		var q := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * (STEP_HEIGHT + 1.2), who.collision_mask, not_them)
		var hit := who.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit["normal"] as Vector3).y >= 0.7 and hit["position"].y > who.global_position.y + 0.02:
			return true
	return false


# Riding (Dec 15, the map builder's note: "make it so players can get on the carousel"). Standing on a ride's body with meta "ride_carry" (a deck
# and all that turns with it, a figure, a belt's plates, a cabin), we go with it: before each step's own move we're moved as far as it went since
# the last step, by the HOST's clock and only as far as the walls let us (rides.gd carry_body: no network traffic; the host allows for it in its
# speed check). A pull-up onto it is carried too, so it lands where the figure has got to. Jumping off it keeps its speed.
# Disguised too (Sara, Dec 17: "they do not rotate with the carousel - it goes through them"): a disguise goes, turns and stops exactly where the
# real prop beside it does, so nothing tells them apart. The camera stays where it was looking (the body turns, the view doesn't), and a round
# prop doesn't roll from it.
var _ride_on: Array = []   # [ride, figure (-1 the deck)] we stood on after the last step; on goods that ride, also [id, seat] (Rides.goods)
var _ride_step := Vector3.ZERO   # how far it took us this step (a round disguise must not roll from it)

const HELD_ON := 0.5             # s in our own body at a wall we don't fit through (time to crouch), then we're slid off sideways (first guess)
var path_t := 0.0                # the moment, by that clock, that we were last taken to
var ride_at := -1.0              # ...while we do ride (-1: we don't): sent with where we are, so that others see us among the goods
var ride_held := 0.0             # s a wall has held us up by now
var _ride_seat := {}
var _ride_waits := false         # it, or a wall that holds up what we stand on
var _ride_left := Vector3.ZERO   # where our last step left us
const NUDGED := 0.02             # m: further from there than this when the next begins, something else has moved us: what is under us now?
const PUT_THERE := 0.25          # ...and further than this it has put us there now (first guesses)


func _ride_along() -> void:
	var host_t: float = Rides.host_now()
	_ride_step = Vector3.ZERO
	var on: Array = _ride_on if _mantle_time <= 0.0 else _ride_at(_mantle_to + Vector3.UP * 0.3, 0.6)
	if not on.is_empty() and (not is_instance_valid(on[0]) or flying):
		on = []
	# (a teleport, a portal, caught, the host's word: nowhere the ride would have taken us from there. Dec 26: up to 23 m off)
	if _mantle_time <= 0.0 and not on.is_empty():
		var put := global_position.distance_to(_ride_left)
		if put > NUDGED:
			on = _ride_at(global_position + Vector3.UP * 0.2, 0.5)
		if put > PUT_THERE:
			path_t = host_t
		elif _on_goods_as_one(on) and on[0].gone_from_under(on, global_position, path_t) and _ride_at(global_position + Vector3.UP * 0.2, 0.5).size() < 3:
			_ride_through(0, true)   # (past what still has a side of us)
			shove(Vector3.ZERO, true)
	if _mantle_time > 0.0:   # (this step ends without a _ride_check: we go with what we pull ourselves up onto)
		ride_at = -1.0 if on.is_empty() else host_t
	if on.is_empty():
		_ride_seat = {}
		_ride_waits = false
		ride_held = 0.0
		if _shove == null and not _went_through.is_empty():
			_off_the_ride()
	elif _mantle_time > 0.0:
		var by: Vector3 = _taken_along(on, Transform3D(global_basis, _mantle_to), [shape_node.shape, shape_node.transform], host_t)["to"] - _mantle_to
		if by.length() < 0.5:
			_mantle_to += by
			_mantle_from += by
	elif _shove != null:   # (what we go with is taken along, and we with it: shoved.gd, went_along)
		_ride_seat = {}
	elif not _yanked():   # (pulled somewhere, the goods beside us don't go by the belt either: vortex.gd)
		_ride_path(on, host_t)
	if _slid_off != null:
		_off_its_rail(host_t - path_t)
	if _shove == null:
		path_t = host_t


func ride_waits() -> bool:
	return _ride_waits


# Going with a shove, what we go with was taken this far by the belt or the cabin under it, up to the moment `t` (Rides.host_now()).
func went_along(by: Vector3, t: float) -> void:
	_ride_step += by
	global_position += by
	path_t = t


# The prop we are goes round with the deck; the camera does not.
func turn_with(turn: float) -> void:
	rotate_y(turn)
	if not pivot.top_level:
		pivot.rotation.y = wrapf(pivot.rotation.y - turn, -PI, PI)


# What we bump into things with, and where it is on us. (As a prop its own box, lying the way we do: while we're shoved ours is slimmer,
# and would get further into a hatch than the real one.)
func ride_solid() -> Array:
	if possessed_type == "":
		return [shape_node.shape, shape_node.transform]
	return Rides.box_of(possessed_type, Basis(Vector3.UP, visual_root.rotation.y) * _fit)


# How far what we stand on takes us from `path_t` to the moment `t` (carry_body's answer).
func _taken_along(on: Array, from: Transform3D, solid: Array, t: float, seat := {}) -> Dictionary:
	if on.size() > 2:
		return on[0].carry_on_goods(on, from, solid[0], solid[1], path_t, t, seat)
	return on[0].carry_body(from, solid[0], solid[1], int(on[1]), path_t, t, seat)


func _ride_path(on: Array, t: float) -> void:
	var ride: Node3D = on[0]
	var solid := ride_solid()
	var got := _taken_along(on, global_transform, solid, t, _ride_seat)
	var to: Vector3 = got["to"]
	if possessed_type != "":
		to = ride.lift_to_deck(to)
	_ride_step = to - global_position
	global_position = to
	_ride_seat = got["seat"]
	_ride_waits = got.get("waits", got["held"])
	# (as a prop on other goods it isn't shoved off yet: first those go on without it, and it comes down. As a real one: rides.gd held_props)
	if possessed_type != "":
		ride_held = ride.held_for(ride_held, got, solid, global_transform, path_t, t) if on.size() == 2 and ride.on_its_floor(global_position, t) else 0.0
		if got["turn"] != 0.0:
			turn_with(got["turn"])
		if not _own_way():
			_ride_through(on[2] if on.size() > 2 else 0, on.size() == 2 and not ride.on_its_floor(global_position, t))
		return
	ride_held = ride_held + minf(t - path_t, 0.1) if got["held"] else 0.0
	if ride_held > HELD_ON:   # (the goods behind us don't stop: off sideways, as fast as the belt goes, and over its rail: _off_its_rail)
		_slid_off = ride


# A wall over a belt has us slid off it: on till we are past its rail and down beside it (Dec 26: we used to be left standing on that).
# Till then we may walk off by ourselves, jump, or crouch and ride on through, as ever.
var _slid_off: Node3D = null

func _off_its_rail(delta: float) -> void:
	var r := _slid_off
	if not is_instance_valid(r) or possessed_type != "" or _own_way() or _mantle_time > 0.0 or _yanked() \
			or not is_on_floor() or r.part_at(global_position, path_t) < -1 and r.to_edge(global_position) < -Bodies.solid(body_role())[0].radius - 0.05 \
			or r.part_at(global_position, path_t) > -2 and ride_held <= HELD_ON:
		_slid_off = null
		return
	move_and_collide(r.outward(global_position) * Rides.ConveyorBelt.SPEED * clampf(delta, 0.0, 0.1))


# Riding as a prop without moving ourselves, nobody and nothing but a wall is in our way, nor pushes us aside: a real one goes by the clock
# (rides.gd), through the goods held up in front of it too. (What stands still of the wheel, its deck, passes a real one's overhang as well.)
# On goods it stands by its middle alone: `off_them`, it has none under that any more, and comes down through what still has a side of it.
func _ride_through(stands_on := 0, off_them := false) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape_node.shape
	q.transform = shape_node.global_transform.translated(Vector3.UP * 0.04)   # (not what it stands on)
	q.collision_mask = collision_mask
	q.exclude = _not_in_way()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var c = hit["collider"]
		if c is PhysicsBody3D and not Rides.ConveyorBelt.is_wall(c) and not Rides.holds_up(c) and c.get_instance_id() != stands_on:
			add_collision_exception_with(c)
			_went_through.append(c)
	if not off_them or not is_on_floor():
		return
	q.transform.origin.y -= 0.08
	q.exclude = _not_in_way()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		if not Rides.goods(get_tree(), hit["collider"]).is_empty():
			add_collision_exception_with(hit["collider"])
			_went_through.append(hit["collider"])


# Off it: what stands still of a ride is solid to us again. (The wheel's rings and its deck are one body: once round, and a disguise shoved
# out onto the deck lay on it as the real one does till the shove was over, and then fell through.)
func _off_the_ride() -> void:
	for b in _went_through.duplicate():
		var n: Node = b if is_instance_valid(b) else null
		while n != null and not n.is_in_group("rides"):
			n = n.get_parent()
		if n != null and not _pinned_by.has(b):
			_feel(b)
			_went_through.erase(b)


# Nobody there, for our feet, our camera and our crosshair: who is invisible, and has a body here all the same because we host
# (remote_player.gd _let_us_by).
var _unfelt: Array[RID] = []

func let_by(body: PhysicsBody3D, on: bool) -> void:
	_unfelt.erase(body.get_rid())
	if on:
		_unfelt.append(body.get_rid())
		add_collision_exception_with(body)
	elif not (body in _went_through or body in _shells or _pinned_by.has(body)):
		remove_collision_exception_with(body)


# What we went through or past is in our way again, but for somebody who isn't to be felt.
func _feel(body: PhysicsBody3D) -> void:
	if not body.get_rid() in _unfelt:
		remove_collision_exception_with(body)


func _not_us() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	out.append_array(_unfelt)
	return out


func _not_in_way() -> Array[RID]:
	var out := _not_us()
	for b in _went_through + _stone:
		if is_instance_valid(b):
			out.append(b.get_rid())
	return out


# After this step's move: what ride (if any) we now stand on; stepped off into the air, keep its speed.
func _ride_check() -> void:
	var was := _ride_on
	_ride_on = []
	_ride_left = global_position
	ride_at = -1.0
	if not get_tree().has_group("rides"):
		return
	if is_on_floor():
		_ride_on = _ride_at(global_position + Vector3.UP * 0.2, 0.5)
		if _ride_on.is_empty():
			for i in get_slide_collision_count():
				var c := get_slide_collision(i)
				var on := _ride_of(c.get_collider())
				# (a real prop rides by its middle alone: a disguise half over a belt's rail or a deck's rim goes with it no longer than that)
				if c.get_normal().y > 0.7 and on != [] and possessed_type == "":
					_ride_on = on
					break
	elif _shove != null and _shove.in_the_air() and not was.is_empty() and is_instance_valid(was[0]):
		return   # (what we go with isn't taken along till it is down: nor are we, and the others are to know)
	elif not was.is_empty() and is_instance_valid(was[0]) and not flying and velocity.y <= 0.5:
		# (didn't jump, just lost the floor for a step: on a slow frame the deck moves further under the body between
		# steps. Still over the ride, it keeps riding, or that step's turn is lost and a disguise falls behind; Dec 17)
		_ride_on = _ride_at(global_position + Vector3.UP * 0.2, 0.8)
	elif not was.is_empty() and is_instance_valid(was[0]) and possessed_type == "" and not flying and velocity.y > 0.5:
		# (jumped off it: the ride's own speed comes along, as it would)
		var ahead: Vector3 = was[0].carry(global_position, int(was[1]), path_t, path_t + 0.1) - global_position if ride_held <= 0.0 else Vector3.ZERO
		velocity.x += ahead.x / 0.1
		velocity.z += ahead.z / 0.1
	# (off those goods and not down on it yet: the next step sees whether they are gone from under us, and how we fall then)
	if _ride_on.size() < 3 and velocity.y <= 0.5 and _on_goods_as_one(was) and not was[0].on_its_floor(global_position, path_t):
		_ride_on = was
	if not _ride_on.is_empty():
		ride_at = path_t


# Do we stand, as a thing and without moving ourselves, on goods that ride?
func _on_goods_as_one(on: Array) -> bool:
	return on.size() > 2 and is_instance_valid(on[0]) and possessed_type != "" and _shove == null and not _yanked() and not PropLib.is_fixed(possessed_type) and not _own_way()


func _ride_at(from: Vector3, down: float) -> Array:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * down)
	q.exclude = _not_in_way()
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var on := [] if hit.is_empty() else _ride_of(hit["collider"])
	# (after a long frame the goods we stand on are where they were for the ray, and it finds the belt: by the clock they are under us)
	if on.size() == 2:
		return on[0].goods_under(global_position, path_t, on)
	return on


func _ride_of(c) -> Array:
	if not (c is Node) or not (c as Node).has_meta("ride_carry"):
		return Rides.goods(get_tree(), c) if c is PhysicsBody3D else []
	var n: Node = c
	while n != null and not n.has_method("carry"):
		n = n.get_parent()
	return [] if n == null else [n, int((c as Node).get_meta("ride_carry"))]


# Slipped on ice: down for a moment (either team), then back up.
func slip() -> void:
	stunned = maxf(stunned, ICE_FALL_TIME)
	_slip_cooldown = 3.0
	velocity.x *= 0.5
	velocity.z *= 0.5
	shake(0.25)
	slipped.emit()
	print("[player] slipped on the ice")


signal slipped


# Hound Out of Hell (a demon's skill, hound_form.gd): on all fours, as low as crouched, and a little faster than on two legs.
var hound_left := 0.0            # s of it still to come

func _on_fours(delta: float) -> void:
	hound_left = maxf(hound_left - delta, 0.0)
	if possessed_type != "" or role != "demon" or frozen or not _ladder.is_empty() or _wet > 0.0:
		hound_left = 0.0


# Skin Swap (a demon's skill; net_game.gd "a borrowed skin" has the host's side): for a while we look, walk and throw like one of the angels. What we throw
# hurts nobody. `guise`: what that angel wears.
var guise := {}
var guise_left := 0.0

# Whose body we are in just now: our own team's, or an angel's.
func body_role() -> String:
	return "angel" if guise_left > 0.0 else role


func put_on(outfit: Dictionary, seconds: float) -> void:
	if role != "demon" or possessed_type != "" or outfit.is_empty() or frozen:
		return
	guise = outfit
	guise_left = clampf(seconds, 0.0, 60.0)
	hound_left = 0.0
	flying = false
	# (an angel's body goes where it looks)
	rotation.y = wrapf(rotation.y + pivot.rotation.y, -PI, PI)
	pivot.rotation.y = 0.0
	var room := _make_room(Bodies.make_shape("angel"), Bodies.height_for("angel"))   # (an angel is half as tall again)
	_apply_form()
	if not room:
		sneaking = true
		_set_crouched(true)   # (down we stay, till there is)
	throw_stamina = THROW_STAMINA_MAX
	exhausted = 0.0
	Effects.transform_poof(get_parent(), global_position, _form_height)
	guised.emit(true)


func take_off_guise() -> void:
	if guise_left <= 0.0 and guise.is_empty():
		return
	guise_left = 0.0
	guise = {}
	if possessed_type == "" and role == "demon":
		_apply_form()
		Effects.transform_poof(get_parent(), global_position, _form_height)
	guised.emit(false)


func _wear_guise(delta: float) -> void:
	guise_left -= delta
	if guise_left <= 0.0 or possessed_type != "" or role != "demon":
		take_off_guise()


# Wing and a Prayer (an angel's skill, hover_flap.gd): a great jump, and from its top the wings hold us there for a moment, more or less.
var hover_left := 0.0            # s of hovering still to come (it counts from the top of the jump)
var _flaps: Node3D

func hovering() -> bool:
	return hover_left > 0.0 and velocity.y <= Skills.HOVER_BOB


func _hover(delta: float, on_floor: bool) -> void:
	if sneaking or stunned > 0.0 or frozen or _wet > 0.0 or on_floor and velocity.y <= 0.0:
		hover_left = 0.0   # (given up, or there is something under us after all)
		return
	_fall_speed = 0.0
	if velocity.y > 0.0 and hover_left >= Skills.hover_time():
		return   # (still on the way up)
	hover_left = maxf(hover_left - delta, 0.0)
	velocity.y = Skills.HOVER_BOB * sin(TAU * hover_left * 2.0 / HoverFlap.LENGTH) - Skills.HOVER_SINK


func strike_down(seconds: float) -> void:
	if role != "demon":
		return
	stunned = maxf(stunned, clampf(seconds, 0.0, 1.0))
	_struck_down = true
	flying = false
	clear_dash()
	velocity = Vector3(0.0, -Skills.WORD_DROP_SPEED, 0.0)
	shake(0.35)


func scare(from: Vector3, seconds: float) -> void:
	if role != "angel":
		return
	feared = maxf(feared, clampf(seconds, 0.0, Skills.fear_time_most()))
	_fear_from = from
	_fear_dir = Vector3.ZERO
	_fear_phase = Vector2(randf() * TAU, randf() * TAU)
	scared.emit()


func powerup_left(kind: String) -> float:
	return powerups.get(kind, 0.0)


# While invisible we see ourselves as a faint ghost (angels see nothing at all).
var _ghost_on := false


# Invisible (to the angels): we see ourselves as a faint ghost. One shared see-through material, built
# while the game starts up (see _warm_ghost), so turning invisible doesn't stall the screen while the
# graphics card builds see-through versions of every part of the model (Ted, Nov 18: 1.5 s freeze).
static var _ghost_mat: StandardMaterial3D


static func ghost_material() -> StandardMaterial3D:
	if _ghost_mat == null:
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_mat.albedo_color = Color(0.7, 0.55, 1.0, 0.25)
	return _ghost_mat


func _warm_ghost() -> void:
	var dot := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radial_segments = 4   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
	s.rings = 2
	s.radius = 0.01
	s.height = 0.02
	dot.mesh = s
	dot.material_override = ghost_material()
	camera.add_child(dot)
	dot.position = Vector3(0, 0, -0.5)
	for i in 3:
		await get_tree().process_frame
	dot.queue_free()


# Only the renderer is told. Every part keeps its own `material_override`, which E changes too (prop_animator.gd: a lamp's
# bulb, the disco ball, the relay's lights): with the ghost put in its place, those animations found the ghost instead of
# their own, and the end of the invisibility put back what was there before E (audit, Dec 22). Every tick while it lasts,
# for the parts E adds or changes.
func _ghostly(on: bool) -> void:
	if on != visual_root.has_meta(PlainFirst.GHOST):
		visual_root.set_meta(PlainFirst.GHOST, true if on else null)
	if not on and not _ghost_on:
		return
	_ghost_on = on
	if not on:
		PlainFirst.again(visual_root, 1000)   # (what this PC never drew may still be waiting for its own look: plain_first.gd)
	for g: GeometryInstance3D in visual_root.find_children("*", "GeometryInstance3D", true, false):
		var m: Material = ghost_material() if on else g.material_override
		RenderingServer.instance_geometry_set_material_override(g.get_instance(), m.get_rid() if m != null else RID())


func _tick_powerups(delta: float) -> void:
	for k in powerups.keys():
		powerups[k] -= delta
		if powerups[k] <= 0.0:
			powerups.erase(k)
			if k == "sense":
				sense_alarm = false
	throw_regen_multiplier = 6.0 if powerup_left("quick_throw") > 0.0 else 1.0
	hatred_regen_multiplier = PowerUps.surge_mult() if powerup_left("fast_hatred") > 0.0 else 1.0
	if powerup_left("quick_run") > 0.0:
		sprint_stamina = SPRINT_MAX
		_sprint_exhausted = false


func _update_sprint(delta: float, wants_to_run: bool) -> void:
	if _sprint_exhausted and sprint_stamina >= SPRINT_RESTART:
		_sprint_exhausted = false
	running = wants_to_run and not _sprint_exhausted and sprint_stamina > 0.0
	if running:
		sprint_stamina = maxf(sprint_stamina - SPRINT_DRAIN * (GameRules.f("fly_sprint") if flying else 1.0) * delta, 0.0)
		_sprint_regen_wait = SPRINT_REGEN_DELAY
		if sprint_stamina <= 0.0:
			_sprint_exhausted = true
	elif _sprint_regen_wait > 0.0:
		_sprint_regen_wait -= delta
	else:
		sprint_stamina = minf(sprint_stamina + SPRINT_REGEN * GameRules.f("angel_sprint" if role == "angel" else "demon_sprint") * TeamLean.mult(role, "stamina") * delta, SPRINT_MAX)


# We stepped in Liquid Fire: every drop of Blessing gone, and it comes back slowly for a while.
func scald(seconds: float) -> void:
	throw_stamina = 0.0
	scalded = maxf(scalded, seconds)


# Blinding Powder went off in our face.
func blind(hold: float, fade: float) -> void:
	if hold + fade >= blinded:
		blinded = hold + fade
		blind_fade = fade


func _update_throw_stamina(delta: float) -> void:
	var slow := Skills.scald_regen() if scalded > 0.0 else 1.0
	scalded = maxf(scalded - delta, 0.0)
	if exhausted > 0.0:
		# (the Hatred Neutralizer's cost: the stamina stays gone until it wears off, then refills as usual)
		exhausted = maxf(exhausted - delta, 0.0)
		throw_stamina = 0.0
		return
	if _throw_regen_wait > 0.0:
		_throw_regen_wait -= delta
	elif burning <= 0.0:   # no refilling while standing in demon fire
		throw_stamina = minf(throw_stamina + THROW_REGEN * slow * throw_regen_multiplier * GameRules.f("throw_regen") * TeamLean.mult(role, "blessing") * delta, THROW_STAMINA_MAX)


# Subtle first-person bob while moving, plus a small dip when landing.
func _update_head_bob(delta: float, ground_speed: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor and _fall_speed > 2.0:
		_land_dip = -minf(_fall_speed * 0.02, 0.15)
		_squash = minf(_fall_speed * 0.025, 0.3) * tuning["camera_kick"]
	if on_floor:
		_fall_speed = 0.0
	_was_on_floor = on_floor
	_land_dip = lerpf(_land_dip, 0.0, minf(delta * 10.0, 1.0))

	var amount: float = tuning["head_bob"]
	var target := 0.0
	if on_floor and ground_speed > 0.5 and amount > 0.0:
		_bob_phase += delta * ground_speed * 1.7   # step rate follows speed
		target = sin(_bob_phase * 2.0) * 0.035 * amount * clampf(ground_speed / 6.0, 0.4, 1.6)
	_bob_offset = lerpf(_bob_offset, target, minf(delta * 12.0, 1.0))
	# Bob only in first person; in third person it just looks like a shaky camera.
	spring.position.y = (_bob_offset + _land_dip) if first_person[role] else 0.0


# Shake the camera (a stomp or a blast nearby, getting hit). Strongest wins.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


# Feel without changing movement: the view widens a touch when you run or dash and
# leans into strafes, your own body squashes when you land, the third-person camera
# glides over steps instead of jolting, and shakes die away.
func _update_camera_juice(delta: float, input_dir: Vector2) -> void:
	var kick: float = tuning["camera_kick"]
	var fov_target := BASE_FOV
	if _dash_time > 0.0:
		fov_target += 14.0 * kick
	elif running:
		fov_target += 6.0 * kick
	if _leaping or _stomping:
		fov_target += 8.0 * kick
	camera.fov = lerpf(camera.fov, fov_target, minf(delta * 8.0, 1.0))
	var lean := -input_dir.x * deg_to_rad(1.6) * kick if first_person[role] and is_on_floor() else 0.0
	_roll = lerpf(_roll, lean, minf(delta * 6.0, 1.0))
	camera.rotation.z = _roll
	# Squash and stretch: flatten on landing, spring back with a little overshoot.
	_squash = lerpf(_squash, 0.0, minf(delta * 9.0, 1.0))
	var sq := 1.0 - _squash
	visual_root.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))
	# Third person: the camera's height lags a little behind sudden small changes (a step, a bump) on the ground.
	# In the air it moves with you. (Ted, Dec 17, the skipping fall: it used to chase you in the air too, and
	# falling faster than about 22 m/s it fell 1.5 m behind, jumped back to you, and fell behind again: a 50 cm
	# jerk of the whole view several times a second, every long fall. Demons play in third person, so demons saw it.)
	var y := global_position.y
	if first_person[role] or absf(y - _cam_y) > 1.5:
		_cam_lag = 0.0   # (first person, or a jump that isn't a step: a teleport, a portal)
	elif is_on_floor():
		_cam_lag = lerpf(_cam_lag + _cam_y - y, 0.0, minf(delta * 12.0, 1.0))
	else:
		_cam_lag = lerpf(_cam_lag, 0.0, minf(delta * 4.0, 1.0))   # (only what's left from the ground eases out)
	_cam_lag = clampf(_cam_lag, -0.5, 0.5)
	_cam_y = y
	if not first_person[role]:
		spring.position.y = minf(_cam_lag, maxf(_over_room, 0.0))   # (never up through a roof)
	# Shake: random jitter that fades.
	if _shake > 0.001:
		camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.15
		camera.v_offset = randf_range(-1.0, 1.0) * _shake * 0.15
		_shake = lerpf(_shake, 0.0, minf(delta * 7.0, 1.0))
	else:
		_shake = 0.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0


# Outline the prop under the crosshair so you know exactly what you'll become.
func _set_hover(prop: Node3D) -> void:
	if prop == _hover_prop and is_instance_valid(prop):
		return
	if is_instance_valid(_hover_prop):
		_apply_outline(_hover_prop, null)
	_hover_prop = prop
	if prop:
		if _outline_mat == null:
			_outline_mat = StandardMaterial3D.new()
			_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT   # only the "shell" shows
			_outline_mat.grow = true
			_outline_mat.grow_amount = 0.04
			_outline_mat.albedo_color = OUTLINE_COLOR
		_apply_outline(prop, _outline_mat)


func _apply_outline(node: Node, material: Material) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			child.material_overlay = child.get_meta("outline", material) if material else null   # (a flag's cloth swings, and its own line with it)
		_apply_outline(child, material)


# Ray straight out of the camera (the crosshair), ignoring ourselves.
func _aim_ray(reach: float, also_skip: Array = []) -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)   # world only, not the invisible map bounds
	var skip := _not_us() + _seen_through
	for n in also_skip:
		skip.append(n.get_rid())
	query.exclude = skip
	return get_world_3d().direct_space_state.intersect_ray(query)


# What the crosshair is on, for picking a prop: the first thing hit, unless that isn't a prop and right
# behind it (through up to three floors or walls) is a prop that may only be reached that way (Cakie, the
# cake hidden under the bakery: Ted, Dec 3, "transformable only through the floor"). That hit says "through".
func _aim_prop(reach: float) -> Dictionary:
	var hit := _aim_ray(reach)
	if hit.is_empty() or hit["collider"].is_in_group("prop"):
		return hit
	var skip := [hit["collider"]]
	for i in 3:
		var behind := _aim_ray(reach, skip)
		if behind.is_empty():
			break
		var c: Node = behind["collider"]
		if c.is_in_group("prop"):
			if PropLib.through_floor(str(c.get_meta("prop_type", ""))):
				behind["through"] = true
				return behind
			break
		if not c is CollisionObject3D:
			break
		skip.append(c)
	return hit


# Left click: TRANSFORM into a copy of the prop you're aiming at (the original stays).
func try_transform() -> bool:
	var hit := _aim_prop(spring.spring_length + POSSESS_REACH)
	if hit.is_empty() or not hit["collider"].is_in_group("prop"):
		return false
	if hit["collider"].get_meta("no_copy", false):
		cant_copy.emit()   # (placed as "can't be copied": the host refuses the form too, main.copy_allowed)
		return false
	force_possess(hit["collider"].get_meta("prop_type"))
	return true


# How long left click is held to be ourselves again (Ted: "make it adjustable", and standard "about 90% of where it is right now": 0.6 s until then).
static func hold_to_return() -> float:
	return GameRules.f("hold_back")


func _leave_possessed() -> void:
	if possessed_index >= 0:
		possessed_index = -1
		released_possessed.emit()


# Become a copy of this prop type (named before possess/transform were split).
func force_possess(type_name: String) -> void:
	if fuse_lit:
		return   # (the fuse is lit: you're going up with it)
	# (props count: a copy let into the crate beside it was shoved out the shortest way, which could be straight down
	# into the floor, and stuck there. It steps a little further aside than a demon does instead, Dec 14.)
	if not _make_room(PropLib.make_shape(type_name), PropLib.height(type_name), true, COPY_NUDGE):
		no_room.emit()
		return
	_leave_possessed()
	possessed_type = type_name
	_apply_form()
	if PropLib.aimed(type_name):   # (it shoots out of its front: that points where you look, not at you, if there is room to stand so)
		var away := pivot.rotation.y - float(PropLib.front(type_name))
		if _pose_clear(Basis(Vector3.UP, rotation.y + away), global_position):
			visual_root.rotation.y = wrapf(away, -PI, PI)
	Effects.transform_poof(get_parent(), global_position, maxf(PropLib.height(type_name), Bodies.height_for(body_role())))
	form_changed.emit()


func unpossess() -> void:
	if possessed_type == "" or fuse_lit:
		return
	if not _make_room(Bodies.make_shape(body_role()), Bodies.height_for(body_role())):
		no_room.emit()
		return
	_leave_possessed()
	possessed_type = ""
	_apply_form()
	Effects.transform_poof(get_parent(), global_position, Bodies.height_for(body_role()))
	form_changed.emit()


# Room to change shape right here? (Playtest, Nov 26: an apple under a table changed back into a demon and
# was stuck inside the table.) The new shape, standing where we are, mustn't overlap anything solid. It's
# lifted a few cm so the floor we stand on doesn't count; other players don't count, but furniture does.
const FIT_LIFT := 0.05


# Room here, or a step away (up to `reach` m, with a clear line to it so never through a wall or a prop)? Moves us
# there. Props block too (props_block false is only for asking whether walls alone leave room): a body changed into
# something that overlaps a prop is pushed out by the physics the shortest way, which can be down into the floor.
# A copy may step further aside (COPY_NUDGE): we're usually right beside the prop we copied, often in clutter.
const NUDGE := 0.5
const COPY_NUDGE := 1.0


func _make_room(shape: Shape3D, height: float, props_block := true, reach := NUDGE) -> bool:
	if _fits(shape, height, props_block, global_position):
		return true
	var space := get_world_3d().direct_space_state
	for d: float in [0.15, 0.3, 0.5, 0.75, 1.0]:
		if d > reach + 0.001:
			break
		for k in 8:
			var a := TAU * k / 8.0
			var to := global_position + Vector3(cos(a), 0.0, sin(a)) * d
			if not _fits(shape, height, props_block, to):
				continue
			var mid := Vector3.UP * minf(height * 0.5, 0.5)
			var ray := PhysicsRayQueryParameters3D.create(global_position + mid, to + mid + (to - global_position).normalized() * 0.3, collision_mask, _not_us())
			if not space.intersect_ray(ray).is_empty():
				continue
			global_position = to
			return true
	return false


# Crouching (the sneak key) makes your own body shorter, on the ground and in the air, so you can jump
# under a low overhang or duck through a low gap (Ted, Nov 27: "a crouch while jumping"). Only out of
# disguise: props keep their size. You stand back up as soon as there's room over your head.
const CROUCH_SHARE := Bodies.CROUCH_SHARE
var crouched := false


func _update_crouch() -> void:
	var want := (sneaking or hound_left > 0.0) and possessed_type == ""
	if want == crouched:
		return
	if not want and not _fits(Bodies.make_shape(body_role()), Bodies.height_for(body_role()), true, global_position):
		sneaking = true   # no room to stand: stay down (and sneaking-slow) until there is
		return
	_set_crouched(want)


func _set_crouched(on: bool) -> void:
	crouched = on
	if possessed_type != "":
		return
	var cap := Bodies.make_shape(body_role())
	if on:
		cap.height = Bodies.low_height(cap)
	shape_node.shape = cap
	shape_node.position.y = cap.height / 2.0
	_form_height = cap.height
	if first_person[role]:
		_pivot_base = _form_height * 0.9   # (eyes come down with you)
		pivot.position.y = _pivot_base


func _fits(shape: Shape3D, height: float, props_block := true, at := Vector3.ZERO) -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(global_transform.basis, at + Vector3.UP * (height / 2.0 + FIT_LIFT))
	q.collision_mask = collision_mask
	q.exclude = _not_us()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var c: Object = hit.get("collider")
		if c is CharacterBody3D or not c is PhysicsBody3D:
			continue   # other players (and disguised demons) get pushed aside, not in the way
		if c.is_in_group("prop") and not props_block:
			continue
		if possessed_index >= 0 and c.get_meta("prop_index", -1) == possessed_index:
			continue   # the prop we're possessing (we're standing inside it on purpose)
		return false
	return true


func confirm_hit() -> void:
	hit_confirmed.emit()


# Called by a projectile that hit us. Only the host's projectiles are real, so this
# only ever runs on the host. Returns whether the hit counted (only demons get hurt).
func take_hit(damage: int, by: Node = null) -> bool:
	if role != "demon" or net_mode == "":
		return false
	hit_taken.emit(damage, by)
	return true


# A random one of our side's taunts (taunts.gd).
func taunt() -> bool:
	if _taunt_cooldown > 0.0:
		return false
	var taunt_name: String = Taunts.pick_random(body_role(), last_taunt)
	last_taunt = taunt_name
	Sfx.put(voice, Taunts.stream(taunt_name))
	voice.pitch_scale = randf_range(0.96, 1.04) * Taunts.pitch(taunt_name)
	voice.play()
	_taunt_cooldown = TAUNT_COOLDOWN
	taunted.emit(taunt_name)
	return true


# The host made us taunt (we sat still too long as a demon). The host tells everyone else.
func forced_taunt(taunt_name: String) -> void:
	last_taunt = taunt_name
	Sfx.put(voice, Taunts.stream(taunt_name))
	voice.pitch_scale = randf_range(0.96, 1.04) * Taunts.pitch(taunt_name)
	voice.play()
	_taunt_cooldown = TAUNT_COOLDOWN


# Throw if the cooldown is done and there's enough blessing stamina.
var throw_seq := 0               # numbers our throws so the host can match up hit claims
var on_claim: Callable           # set by the network code for joined players


func hold_throw_every() -> float:
	return QUICK_HOLD_THROW_EVERY if powerup_left("quick_throw") > 0.0 else HOLD_THROW_EVERY


# E as a disguised demon: the prop does its thing (prop_anims.gd), here straight away; main passes it on.
var anim_presses := 0
var fuse_lit := false     # (an explosive's fuse is burning: no going back)
var _anim_cd := 0.0
# A firework rocket we set off (prop_anims.gd): it burns upward for a moment, and bursts when its time is up
# unless we have changed form by then (main / the host check `rocket_serial`).
var rocket_serial := 0
var _rocket_left := 0.0
var _rocket_burn := 0.0


func try_animate() -> bool:
	if role != "demon" or possessed_type == "" or not PropAnims.can_animate(possessed_type) or _anim_cd > 0.0 or fuse_lit or _rocket_left > 0.0:
		return false
	if PropAnims.is_rocket(possessed_type):
		if frozen:
			return false
		rocket_serial += 1
		_rocket_left = PropAnims.ROCKET_TIME + 0.5
		_rocket_burn = PropAnims.ROCKET_BURN
		velocity.y = PropAnims.ROCKET_SPEED
		flying = false
	_anim_cd = PropAnims.cooldown(possessed_type)
	anim_presses = load("res://scripts/power_links.gd").next_press(possessed_type, anim_presses)
	fuse_lit = PropAnims.is_explosive(possessed_type)
	if visual_root.get_child_count() > 0:
		PropAnims.press(visual_root.get_child(visual_root.get_child_count() - 1), possessed_type, anim_presses)
	animate_pressed.emit(anim_presses)
	return true


# Caught in an explosive prop's blast: stunned stiff for a moment (either team), no throwing.
func daze(seconds: float) -> void:
	stunned = maxf(stunned, clampf(seconds, 0.0, 3.0))
	shake(0.6)
	print("[player] dazed by an explosion")


static func throw_cost() -> float:
	return THROW_COST * GameRules.f("throw_cost")


func try_throw() -> bool:
	if stunned > 0.0 or aim_forfeit() or exhausted > 0.0:
		return false
	if _throw_cooldown > 0.0 or throw_stamina < throw_cost():
		return false
	_throw_strength = clampf(throw_stamina / (THROW_STAMINA_MAX * WEAK_THROW_BELOW), 0.0, 1.0)
	throw_stamina -= throw_cost()
	_throw_regen_wait = THROW_REGEN_DELAY
	_shoot()
	return true


func _shoot() -> void:
	var p: Node3D = Projectile.new()
	p.color = Blessings.color(blessing)   # before add_child: its glow is built on entering the world
	p.kind = blessing
	if guise_left > 0.0:
		p.damage = 0
	p.visual_only = net_mode == "client"  # joined players only show throws; the host decides hits
	get_parent().add_child(p)
	var forward := -camera.global_transform.basis.z
	# In third person, start the throw at the angel's hand height, not back at the camera.
	# Either way, aim at whatever is under the crosshair.
	var eye := camera.global_position - global_position
	var start := ThrowStart.of(self, eye.y, Vector3(eye.x, 0.0, eye.z) + forward * 0.6)
	var direction := forward
	if not first_person[role]:
		start = ThrowStart.of(self, 1.4 * (CROUCH_SHARE if crouched else 1.0), forward * 0.6)
		var hit := _aim_ray(100.0)
		var aim_point: Vector3 = hit["position"] if not hit.is_empty() else camera.global_position + forward * 100.0
		direction = (aim_point - start).normalized()
	p.global_position = start
	# Running low on stamina: the throw gets weaker (slower, droops sooner).
	p.velocity = direction * PROJECTILE_SPEED * GameRules.f("throw_speed") * lerpf(0.35, 1.0, _throw_strength) + Vector3.UP * 0.6
	p.gravity = lerpf(16.0, PROJECTILE_GRAVITY * GameRules.f("throw_drop"), _throw_strength)
	p.shooter = self
	throw_seq += 1
	if p.visual_only and on_claim.is_valid():
		var seq := throw_seq
		p.on_claim = func(eid, point): on_claim.call(seq, eid, point)
	_throw_cooldown = THROW_COOLDOWN
	_since_throw = 0.0
	threw.emit(blessing)
	launched.emit(start, p.velocity, blessing, p.gravity, throw_seq)
	if _rig:
		_rig.play_action("Throw", 0.45)


func _settle_view(delta: float, input_dir: Vector2) -> void:
	if linger_left > 0.0:
		return   # (looking back at where we were caught: the view is ours to swing round)
	if body_role() == "angel":
		# Let go of Alt: the view swings back to straight ahead.
		if not Input.is_action_pressed("free_look") and pivot.rotation.y != 0.0:
			pivot.rotation.y = lerp_angle(pivot.rotation.y, 0.0, minf(12.0 * delta, 1.0))
			if absf(pivot.rotation.y) < 0.002:
				pivot.rotation.y = 0.0
	elif possessed_type == "" and input_dir != Vector2.ZERO and not frozen:
		# A demon in its own body turns to face where it's walking; the camera stays put.
		var walk := move_basis() * Vector3(input_dir.x, 0.0, input_dir.y)
		var face := atan2(-walk.x, -walk.z)
		var new_yaw := lerp_angle(rotation.y, face, minf(10.0 * delta, 1.0))
		pivot.rotation.y = wrapf(pivot.rotation.y - wrapf(new_yaw - rotation.y, -PI, PI), -PI, PI)
		rotation.y = new_yaw


# Holding the Minion key: it walks to the ground under the crosshair.
func _steer_minion() -> void:
	if not is_instance_valid(minion):
		return
	var held: bool = _hold_key_down("minion") if test_input.is_empty() else test_input.get("minion", false)
	if held and not frozen:
		var hit := _aim_ray(80.0, [minion])   # (looking right at it still steers past it)
		if not hit.is_empty():
			minion.steering = true
			minion.walk_to(hit["position"])
	elif minion.steering:
		minion.stop()


# No standing on other players' heads (angels, or demons in their own body), or on
# a cherub: you slide right off. Standing on a demon disguised as a prop is fine,
# that's just a prop.
func _slide_off_heads() -> void:
	_unpin()
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider()
		if other == null:
			continue
		# Someone (or a cherub) on OUR head: we don't feel them, so we can walk out
		# from under (they drop off on their own screen once we're gone).
		if col.get_normal().y < -0.5 and _is_someone(other):
			add_collision_exception_with(other)
			_pinned_by[other] = true
			continue
		if col.get_normal().y < 0.6:
			continue
		var on_body: bool = (other.get("eid") != null or other.get("life") != null) and other.get("form") == ""
		if on_body or other.get("cherub_id") != null:
			var away := Vector3(global_position.x - other.global_position.x, 0.0, global_position.z - other.global_position.z)
			if away.length() < 0.05:
				away = -global_transform.basis.z
			away = away.normalized()
			velocity.x = away.x * 4.0
			velocity.z = away.z * 4.0
			velocity.y = minf(velocity.y, -1.0)
			global_position += away * 0.06
			return


var _pinned_by := {}   # bodies we're letting pass through because they were on our head (or a loose prop's: passed_by)


# A loose prop on the move goes by the box of the prop we look like (look_alikes.gd), not by our body. Where the two still meet, a
# corner that grazes us or one that has come to lie on our head, it mustn't push us, as it doesn't push the real prop: the engine
# used to shove us out of its way, 10 m before a pumpkin (Dec 26). And we walk out from under it. (knock.gd, every step of it)
const TOUCHING := 0.04   # m: as good as touching

func passed_by(thing: PhysicsBody3D) -> void:
	if possessed_type == "" or thing == self or _pinned_by.has(thing) or global_position.distance_squared_to(thing.global_position) > 64.0 \
			or not _meets(thing, TOUCHING):
		return
	if _reach_of(thing).y < global_position.y + 0.1:   # (that one we stand on)
		if not Shoved.goes(thing) or hanging or flying or _shove != null or _own_way() or not is_on_floor() or _on_a_path():
			return
		_from_under.goes(thing)
		_hang_over()
	add_collision_exception_with(thing)
	_pinned_by[thing] = true


func _hang_over() -> void:
	hanging = true
	_hang_at = global_position
	_hang_walk = true
	_hang_fly = true


# What we lie on goes from under us: knocked away, or somebody else disguised who moves off. Whatever lies on a prop stays where it is till that
# is clear of it, and then comes straight down (held_up.gd). So do we, unless we move off by ourselves: from_under.gd. (The engine had us
# hop 0.3 m as it rocked under us, and slide off to one side, and that told who we are.)
const FromUnder = preload("res://scripts/from_under.gd")
var _from_under := FromUnder.new()

func _lie_over(delta: float) -> void:
	if possessed_type == "" or not hanging and (flying or _shove != null or _own_way() or not is_on_floor() or _on_a_path()):
		_from_under.forget()
		return
	if hanging and not _from_under.held() and not _from_under.stays:
		return   # (we hang here for another reason: a prop that is fixed in place does)
	if _from_under.asked:
		return   # (_tip_off is at it)
	for n: PhysicsBody3D in _from_under.look(self, possessed_type, solid_shape()[1], delta):
		if not _pinned_by.has(n):
			add_collision_exception_with(n)
			_pinned_by[n] = true
	if not _from_under.held():
		return
	_from_under.stays = false
	if not hanging:
		_hang_over()
	var game := get_tree().get_first_node_in_group("main_game")
	if game == null or game.get("held_up") == null:
		_from_under.forget()
		hanging = false
		return
	match _from_under.then(self, possessed_type, solid_shape()[1], game.held_up._under, delta):
		FromUnder.DROPS:
			_from_under.forget()
			hanging = false
			shove(Vector3.ZERO, true)
		FromUnder.TIPS:
			_from_under.asked = true
			_tip_off(game)


# (then it is the ride that has us, or _ride_along sees that our goods are gone)
func _on_a_path() -> bool:
	return not _ride_on.is_empty() and is_instance_valid(_ride_on[0])


# ...but it has stopped half way, or something else has an edge of us: the real prop tips off as prop_settle.gd works it out, or stays. So do we.
func _tip_off(game: Node) -> void:
	var way: Dictionary = await game.fall_of(self, _from_under.going()) if game.has_method("fall_of") else {}
	if not _from_under.asked or not hanging:
		return   # (moved off meanwhile, shoved, or somebody else now)
	var them := _from_under.all_of_them()
	_from_under.forget()
	hanging = false
	if not way.is_empty():
		shove(Vector3.ZERO, true)
		if _shove != null:
			_shove.follow(way["keys"], way["offset"])
		return
	for it: Node in them:   # (we stand on it as ever)
		if _pinned_by.has(it):
			_feel(it)
			_pinned_by.erase(it)
	_stay_over()


# A shove is spent: the real prop would go on from here if nothing were under its middle (from_under.gd comes_to_rest).
func _come_to_rest(knocked: bool) -> void:
	var game := get_tree().get_first_node_in_group("main_game")
	if game == null or game.get("held_up") == null or _on_a_path():
		return
	match _from_under.comes_to_rest(self, possessed_type, solid_shape()[1], knocked, game.held_up):
		FromUnder.DROPS:
			shove(Vector3.ZERO, true)
		FromUnder.TIPS:
			_hang_over()
			_tip_off(game)
		_:
			_stay_over()


# It stays, so we do: also by an edge narrower than what our box is slimmer (_slim), or leaning on the corner of what we are partly in.
func _stay_over() -> void:
	if not test_move(global_transform, Vector3.DOWN * LookAlikes.ON):
		_from_under.stays = true
		_hang_over()


# A door swings through us while we're invisible (door_leaf.gd): it goes where it would if nobody were here, and we walk out of it.
const LEAF_CLEAR := 0.05   # m
var _leaves := {}          # leaf -> [the middle of its box, half its size]

func pass_leaf(leaf: PhysicsBody3D, then: Transform3D, c: Vector3, h: Vector3) -> void:
	if not _leaves.has(leaf) and _in_leaf(then, c, h):
		add_collision_exception_with(leaf)
		_leaves[leaf] = [c, h]


func _in_leaf(at: Transform3D, c: Vector3, h: Vector3) -> bool:
	return DoorLeaf._into(at, c, h, shape_node.shape, shape_node.global_transform) > -LEAF_CLEAR


func _past_leaves() -> void:
	for leaf in _leaves.keys():
		if not is_instance_valid(leaf):
			_leaves.erase(leaf)
		elif not _in_leaf(leaf.global_transform, _leaves[leaf][0], _leaves[leaf][1]):
			remove_collision_exception_with(leaf)
			_leaves.erase(leaf)


# Is it within `near` m of our box?
func _meets(thing: PhysicsBody3D, near: float) -> bool:
	var t := _looks_like(thing)
	return t != "" and DoorLeaf._into(FromUnder.middle(thing, t), Vector3.ZERO, PropLib.dims(t) * 0.5,
			shape_node.shape, shape_node.global_transform) > -near


static func _looks_like(thing: Node) -> String:
	return FromUnder.looks_like(thing)


# How low and how high it reaches (x, y).
static func _reach_of(thing: Node3D) -> Vector2:
	var t := _looks_like(thing)
	var mid := FromUnder.middle(thing, t)
	var half := PropLib.half_tall(t, mid.basis)
	return Vector2(mid.origin.y - half, mid.origin.y + half)


func _is_someone(n: Object) -> bool:
	return n.get("eid") != null or n.get("life") != null or n.get("cherub_id") != null


# Once whoever was on our head is clear of us, we can bump into them again.
func _unpin() -> void:
	for n in _pinned_by.keys():
		if is_instance_valid(n) and (n.get("ridden_on") != null and n.ridden_on == self or n == prop_ride.on):
			continue
		if not is_instance_valid(n):
			_pinned_by.erase(n)
			continue
		if n.has_meta("prop_type") or _looks_like(n) != "":
			if (n.is_in_group("prop") and (n.has_node("Knock") or _reach_of(n).x > global_position.y + _form_height * 0.5) or Shoved.goes(n)) and _meets(n, TOUCHING) or _meets(n, 0.0):
				continue   # (still going by, or lying on us, or we in it)
			if not n in _went_through and not n in _shells:
				_feel(n)
			_pinned_by.erase(n)
			continue
		var off: Vector3 = n.global_position - global_position
		if Vector2(off.x, off.z).length() > 1.4 or off.y > 3.0 or off.y < -1.0:
			_feel(n)
			_pinned_by.erase(n)


signal hatred_bonus(amount, reason)


# The host (or practice game) says we were naughty: have some Hatred.
func add_hatred(amount: float, reason: String) -> void:
	if role != "demon":
		return
	hatred = clampf(hatred + amount, 0.0, HATRED_MAX)
	hatred_bonus.emit(amount, reason)


# Where we look from there, as everyone else should see it (an angel's head follows it: head_look.gd): up, round to the left. Nobody is ever told a
# demon's, disguised or not. (In an angel's skin it is an angel's: one that never moved its head would be known by it.)
func shown_look() -> Vector2:
	return Vector2(pivot.rotation.x, pivot.rotation.y) if body_role() == "angel" and not pivot.top_level else Vector2.ZERO


# Which way our body or prop faces, as everyone else should see it.
# Where our own screen has us: what an angel riding on us is drawn on (remote_player.gd rides). And nobody is held down by somebody on their back.
func drawn_now() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rotation.y), _smooth.global_position)


func passes_rider(who: Node3D) -> void:
	add_collision_exception_with(who)
	_pinned_by[who] = true


func shown_yaw() -> float:
	return rotation.y + visual_root.rotation.y
