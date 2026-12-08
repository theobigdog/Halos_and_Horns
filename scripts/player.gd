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
signal released_possessed                 # we left a real (possessed) prop behind
signal bumped(thing, impulse)             # we ran into a loose prop, or a disguised demon: shove it (host decides)
signal no_room                            # tried to change into something that doesn't fit here
signal cant_possess                       # that placed prop is marked "can't be possessed" (copying it is fine)
signal animate_pressed(n)                 # E: our disguise does its thing (the n-th press since we became it)
signal door_pressed(at)                   # E on a door, online: main passes it to the host (at = the door's key)

const GameRules = preload("res://scripts/game_rules.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Projectile = preload("res://scripts/projectile.gd")
const Effects = preload("res://scripts/effects.gd")
const FxWarmup = preload("res://scripts/fx_warmup.gd")
const Blessings = preload("res://scripts/blessings.gd")
const Taunts = preload("res://scripts/taunts.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const PowerUps = preload("res://scripts/powerups.gd")
const Skills = preload("res://scripts/skills.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")

const ANGEL_SPEED := 6.0
const DEMON_SPEED := 6.5
const MOUSE_SENSITIVITY := 0.0025
const PROJECTILE_SPEED := 80.0
const PROJECTILE_GRAVITY := 4.0
const WEAK_THROW_BELOW := 0.25    # under 25% blessing stamina, throws get slower and droop more
const POSSESS_REACH := 6.0        # how far past the camera a demon can possess
const THIRD_PERSON_DISTANCE := 3.5
const HOLD_TO_RETURN := 0.6       # seconds to hold left click to leave a prop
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

# Movement feel. Live-editable from the F1 tuning panel to compare settings.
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
var _pull_target := Vector3.ZERO
var _pull_time := 0.0
var minion: Node3D = null     # our decoy, if we have one out (main creates it)
var vanish_time := 0.0         # Invisibility: seconds left
var pick_minion_form: Callable # main: a random prop type that's on the map right now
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
var _cam_y := 0.0              # smoothed camera height in third person (steps and bumps)

var shape_node: CollisionShape3D
var visual_root: Node3D
var _flames: CPUParticles3D
var pivot: Node3D
var spring: SpringArm3D
var camera: Camera3D
var voice: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("snow_walker")   # (leaves footprints in snow: snow_tracks.gd)
	floor_max_angle = deg_to_rad(50.0)   # (stairs' smooth ramps are about 45 degrees)
	# Never get carried or launched by something moving under or next to us (other
	# players' bodies jump around as positions arrive). There are no moving platforms.
	platform_floor_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	collision_mask = 1 | 2   # the world, plus the invisible map walls and ceiling
	shape_node = CollisionShape3D.new()
	add_child(shape_node)
	visual_root = Node3D.new()
	add_child(visual_root)
	_flames = Effects.fly_flames()   # flying: flames from under you (you see them in third person)
	add_child(_flames)
	_flames.position.y = 0.1
	pivot = Node3D.new()
	add_child(pivot)
	spring = SpringArm3D.new()
	spring.margin = 0.2
	spring.collision_mask = 0   # (it only holds the camera: _update_boom keeps it out of things)
	spring.add_excluded_object(get_rid())
	pivot.add_child(spring)
	camera = Camera3D.new()
	spring.add_child(camera)
	camera.current = true
	_warm_ghost()
	FxWarmup.shaders(camera)
	voice = AudioStreamPlayer3D.new()
	voice.bus = Sfx.BUS
	voice.unit_size = 6.0
	voice.max_distance = 70.0
	voice.position.y = 1.0
	add_child(voice)
	set_role(role)


func set_role(new_role: String) -> void:
	end_linger(false)
	role = new_role
	possessed_type = ""
	look_target_type = ""
	_holding = false
	hold_fraction = 0.0
	_set_hover(null)
	pivot.rotation = Vector3.ZERO
	throw_stamina = THROW_STAMINA_MAX
	sprint_stamina = SPRINT_MAX
	_sprint_exhausted = false
	hatred = HATRED_MAX           # demons start full, so they can fly to a hiding spot
	last_taunt = ""
	possessed_index = -1
	flying = false
	skill_lock = 0.0
	skill_cd.clear()
	melee_cd = 0.0
	clear_dash()
	_pull_time = 0.0
	burning = 0.0
	feared = 0.0
	vanish_time = 0.0
	powerups.clear()
	sense_alarm = false
	_mantle_time = 0.0
	_let_go()
	_leaping = false
	_stomping = false
	_apply_form()


# The wardrobe's last slot: an angel's blessing type, a demon's flame colour.
func _apply_trail() -> void:
	var o: Dictionary = outfits.get(role, {})
	if role == "angel" and o.get("trail", "") in Blessings.names():
		blessing = o["trail"]
	elif role == "angel":
		blessing = "holy_light"   # (a trail with no blessing of its own here yet: the first one)
	elif role == "demon" and _flames:
		Effects.tint_flames(_flames, Characters.trail_color("demon", o))


func _apply_form() -> void:
	_rig = null
	_tumble = Basis()
	_tip_left = 0.0
	_pose_lift = 0.0
	crouched = false
	anim_presses = PropLib.state_of(possessed_type)   # (a prop placed lit / open: E goes on from there)
	fuse_lit = false
	_rocket_left = 0.0
	_rocket_burn = 0.0
	rocket_serial += 1   # (a new form: whatever rocket was in the air is called off)
	for child in visual_root.get_children():
		child.queue_free()
	_ghost_on = false   # a new look: (still invisible?) the next frame makes it ghostly again
	visual_root.rotation.y = 0.0
	if possessed_type != "":
		visual_root.add_child(PropLib.make_visual(possessed_type))
		shape_node.shape = PropLib.make_shape(possessed_type)
		_form_height = PropLib.height(possessed_type)
	else:
		var body := Bodies.make(role, outfits.get(role, {}))
		_apply_trail()
		visual_root.add_child(body)
		_rig = body if body.has_method("play_action") else null
		shape_node.shape = Bodies.make_shape(role)
		_form_height = Bodies.height_for(role)
	shape_node.position.y = _form_height / 2.0
	_apply_camera()


func _apply_camera() -> void:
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


# The third-person camera keeps out of walls and hills by itself (Ted, Dec 3: "weird flicker"). The SpringArm
# used to do it, snapping the camera to whatever its ray hit each physics frame: looking down a slope with the
# land rising behind you, the ray skimmed the bent ground and hit it near you one frame, missed it the next, so
# the camera jumped in and out every frame. Now a small ball is swept back from the pivot, the camera comes in
# quickly when something's there and goes back out gently (at most BOOM_OUT m/s), so a near miss can't flicker.
const BOOM_OUT := 5.0       # m/s back out (a first guess)
const BOOM_IN := 20.0       # how quickly it pulls in (per second, as a share of the gap)
const BOOM_BALL := 0.2      # the ball's radius (the spring's old margin)
var cam_back := THIRD_PERSON_DISTANCE   # how far back the camera wants to be
var _boom_ball: SphereShape3D


func _set_boom(length: float) -> void:
	cam_back = length
	spring.spring_length = length


func _update_boom(delta: float) -> void:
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
	q.exclude = [get_rid()]
	var r := get_world_3d().direct_space_state.cast_motion(q)
	var target := cam_back * (r[0] if r.size() > 0 else 1.0)
	var now := spring.spring_length
	if target < now:
		now = lerpf(now, target, minf(delta * BOOM_IN, 1.0))
	else:
		now = move_toward(now, target, delta * BOOM_OUT)
	spring.spring_length = now


# How far up and down you can look. (Ted, Nov 28: "we need to be able to look directly straight up. Sometimes
# demons are assholes and fly right above you and there is nothing you can do." Up stopped at 69 degrees.)
const LOOK_DOWN := -1.45
const LOOK_UP := 1.55


func look(mouse_move: Vector2) -> void:
	var turn: float = -mouse_move.x * MOUSE_SENSITIVITY
	if linger_left > 0.0 or _free_looking():
		pivot.rotation.y = wrapf(pivot.rotation.y + turn, -PI, PI)   # only the camera swings round
	else:
		rotate_y(turn)                                                # you (or your prop) turn too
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
	if role == "demon":
		return not Input.is_action_pressed("run")
	return Input.is_action_pressed("free_look")


# An angel looking round at itself with Alt (Ted, Dec 7: "If you're in alt-spin to look at yourself as a hunter,
# you just forfeit your aim until you flip it back around"): while the view is swung off straight ahead, no throw,
# swing or skill goes anywhere, and main.gd hides the crosshair. It comes back once the view has swung home.
func aim_forfeit() -> bool:
	return role == "angel" and linger_left <= 0.0 and not pivot.top_level and absf(pivot.rotation.y) > 0.02


# Which way the movement keys push: demons move relative to the camera (so you
# can glide your view while strafing); angels relative to their body.
func move_basis() -> Basis:
	var yaw := rotation.y + (pivot.rotation.y if role == "demon" else 0.0)
	return Basis(Vector3.UP, yaw)


func toggle_view() -> void:
	first_person[role] = not first_person[role]
	_apply_camera()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_throw_cooldown = 0.3   # don't fire on the click that grabs the mouse
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		look(event.relative)
		return
	if event.is_action_pressed("toggle_view"):
		toggle_view()
		return
	if event.is_action_pressed("cycle_blessing") and role == "angel":
		cycle_blessing()
		return
	# Taunts work even during the hiding period - trash talk is half the game.
	if event.is_action_pressed("taunt_random"):
		taunt(false)
		return
	if event.is_action_pressed("taunt_signature"):
		taunt(true)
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
		if role == "angel":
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
		if _hold_time < HOLD_TO_RETURN:
			try_transform()


func _physics_process(delta: float) -> void:
	if linger_left > 0.0:
		linger_left -= delta
		pivot.global_position = _linger_at.origin
		if linger_left <= 0.0 or (input_enabled and Input.is_action_just_pressed("jump")):
			end_linger(linger_go)
	_update_boom(delta)
	_throw_cooldown = maxf(_throw_cooldown - delta, 0.0)
	if _flames.emitting != flying:
		_flames.emitting = flying
	if _rig:
		_rig.flying = flying
		_rig.crouching = sneaking
	_since_throw += delta
	_taunt_cooldown = maxf(_taunt_cooldown - delta, 0.0)
	melee_cd = maxf(melee_cd - delta, 0.0)
	skill_lock = maxf(skill_lock - delta, 0.0)
	for id in skill_cd:
		skill_cd[id] = maxf(skill_cd[id] - delta * (3.0 if powerup_left("quick_skills") > 0.0 else 1.0), 0.0)
	_tick_powerups(delta)
	if vanish_time > 0.0:
		vanish_time -= delta
	_ghostly(vanish_time > 0.0)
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
	_move_dir = input_dir
	_steer_minion()
	_settle_view(delta, input_dir)

	_update_crouch()

	# Hatred always refills; flying spends it faster than it refills (unless boosted).
	if role == "demon":
		flying = want_fly and "fly" in loadout["demon"] and not frozen and hatred > 0.5 and skill_lock <= 0.0 and not _struck_down
		hatred += HATRED_REGEN * hatred_regen_multiplier * GameRules.f("hatred_regen") * delta
		if flying:
			hatred -= HATRED_FLY_DRAIN * GameRules.f("fly_drain") * delta
		hatred = clampf(hatred, 0.0, HATRED_MAX)
	else:
		flying = false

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
	var jump_held: bool = test_input.get("jump", false) if not test_input.is_empty() else (controls_active and Input.is_action_pressed("jump"))
	if not _ladder.is_empty() and not _may_climb():
		_let_go()
	elif _ladder.is_empty() and _ladder_cool <= 0.0 and _may_climb():
		_try_ladder(input_dir, want_jump)
	if _pull_time > 0.0:
		_pull_step(delta)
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
		elif not on_floor:
			var g: float = gravity * tuning["gravity_scale"] * GameRules.f("gravity")
			if velocity.y < 0.0:
				g *= tuning["fall_multiplier"]   # fall faster than you rise: less floaty
			velocity.y -= g * delta
			_fall_speed = maxf(_fall_speed, -velocity.y)
		_rocket_left = maxf(_rocket_left - delta, 0.0)
		if _rocket_burn > 0.0:   # (a rocket under us: straight up while it burns, whatever else is going on)
			_rocket_burn -= delta
			velocity.y = maxf(velocity.y, PropAnims.ROCKET_SPEED)
			_fall_speed = 0.0
		# A little forgiveness: jump just after running off a ledge, or press it just
		# before landing. (Same jump either way.)
		_coyote = tuning["coyote_time"] if on_floor else _coyote - delta
		_jump_buffer = tuning["jump_buffer"] if want_jump else _jump_buffer - delta
		if _jump_buffer > 0.0 and (on_floor or (_coyote > 0.0 and velocity.y <= 0.0)) and not flying:
			# (a rule's "jump height" x2 means twice as high: the take-off speed goes up by its square root)
			var jump_rule := sqrt(GameRules.f("angel_jump" if role == "angel" else "demon_jump"))
			velocity.y = (Skills.LEAPER_JUMP * sqrt(GameRules.f("leap_jump")) if _is_leaper() else tuning["jump_velocity"]) * jump_rule
			_leaping = _is_leaper()
			_jump_buffer = 0.0
			_coyote = 0.0

		_update_sprint(delta, want_run and not sneaking and input_dir != Vector2.ZERO)

		var direction := move_basis() * Vector3(input_dir.x, 0.0, input_dir.y)
		direction.y = 0.0
		direction = direction.normalized()
		var speed := ANGEL_SPEED * GameRules.f("angel_speed") if role == "angel" else PropLib.speed(possessed_type) * GameRules.f("demon_speed")
		if burning > 0.0:
			speed *= maxf(1.0 - (1.0 - Skills.FIRE_SLOW) * GameRules.f("fire_slow"), 0.1)
		if running:
			speed *= RUN_MULTIPLIER
		elif sneaking:
			speed *= SNEAK_MULTIPLIER
		# Accelerate toward the wanted speed instead of snapping to it: gives weight.
		var target := Vector2(direction.x, direction.z) * speed
		var rate: float
		if not on_floor and input_dir == Vector2.ZERO:
			rate = 0.0                     # no keys held in the air: keep your momentum
			target = current
		elif not on_floor:
			rate = Skills.LEAP_AIR_ACCEL if _leaping else (Skills.LEAPER_AIR_ACCEL if _is_leaper() else tuning["air_accel"])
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
	_leap_peak = global_position.y if is_on_floor() else maxf(_leap_peak, global_position.y)
	if _stomping:
		clear_dash()
		velocity = Vector3(0.0, -Skills.STOMP_SPEED, 0.0)
	var before_slide := velocity
	var floored := is_on_floor()
	move_and_slide()
	if floored and not flying and is_on_wall() and Vector2(before_slide.x, before_slide.z).length() > 0.5:
		_try_step_up(before_slide, delta)
	# (stepping up pops us up a little: the camera and body catch up smoothly)
	if _step_lift < 0.0:
		_step_lift = minf(_step_lift + delta * 3.0, 0.0)
		visual_root.position.y = _step_lift
		pivot.position.y = _pivot_base + _step_lift
	_slip_cooldown = maxf(_slip_cooldown - delta, 0.0)
	_on_ice = false
	if is_on_floor():
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 0.4)
		q.exclude = [get_rid()]
		var under := get_world_3d().direct_space_state.intersect_ray(q)
		_on_ice = not under.is_empty() and under["collider"] is Node and (under["collider"] as Node).is_in_group("ice")
	_check_bumps(before_slide)
	_slide_off_heads()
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
		throw_stamina = maxf(throw_stamina - Skills.FIRE_BLESSING_BURN * delta, 0.0)

	_update_prop_pose(delta, (test_input.get("run", false) if not test_input.is_empty() else Input.is_action_pressed("run")) and controls_ok())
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
		hold_fraction = minf(_hold_time / HOLD_TO_RETURN, 1.0)
		if _hold_time >= HOLD_TO_RETURN:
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
	velocity = _dash_dir * tuning["dash_speed"] * GameRules.f("dash_speed")
	if _dash_time > 0.0:
		return
	var carry: float = tuning["dash_carry"]
	_momentum = Vector2(velocity.x, velocity.z) * carry
	_momentum_ref = _momentum.length()
	velocity.y *= carry
	# The walking part starts from nothing: all the sideways speed is momentum now.
	velocity.x = _momentum.x
	velocity.z = _momentum.y
	var local := global_transform.basis.inverse() * Vector3(_momentum.x, 0.0, _momentum.y)
	_steer_local = Vector2(local.x, local.z).normalized()


# Dash momentum follows where you steer (the keys you hold, turned by where you
# face), and steering is what costs it. Every bit of turning takes a share of the
# momentum the dash gave you: turned slowly, a full 180 costs only dash_turn_loss
# of it; at dash_sharp_turn degrees per second or faster a 180 costs all of it.
# Swapping keys (strafing) is an instant turn, so it always costs the most.
func _update_dash_momentum(delta: float, input_dir: Vector2, on_floor: bool) -> void:
	var speed := _momentum.length()
	if speed <= 0.0:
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
	_momentum = Vector2(push.x, push.z)
	_momentum_ref = _momentum.length()
	var local := global_transform.basis.inverse() * Vector3(push.x, 0.0, push.z)
	_steer_local = Vector2(local.x, local.z).normalized()
	velocity.x = push.x
	velocity.z = push.z
	velocity.y = maxf(velocity.y, push.y)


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


# Called when the host (or practice game) yanks us somewhere.
# ---- Props that roll, tumble and get knocked over (Ted, Nov 27) ----
# As a prop, moving about without Shift: round things (and anything lying on its side) roll the way you go,
# riding up and down over their own lumps; things standing up slide. Shift (no sneaking in prop form) rights the
# prop and keeps it upright while you move. Get shoved hard enough and you go over, like the real prop would.
# Only the look turns: the body underneath is the same, so steps, curbs and stairs still work. The pose goes to
# everyone else with our position (net_game c_state), so they see the same.
var _tumble := Basis()          # the prop's turn (about its middle), relative to its standing pose
var _tip_axis := Vector3.ZERO   # knocked over: turning about this axis...
var _tip_left := 0.0            # ...this much more
var _pose_lift := 0.0
var _last_pose_pos := Vector3.ZERO
static var _hulls := {}         # prop type -> some of its look's points (for what it rests on)


func controls_ok() -> bool:
	return not test_input.is_empty() or (input_enabled and not frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func prop_pose() -> Transform3D:
	if possessed_type == "" or visual_root.get_child_count() == 0:
		return Transform3D.IDENTITY
	return (visual_root.get_child(visual_root.get_child_count() - 1) as Node3D).transform


func is_tipped() -> bool:
	return _tumble.y.dot(Vector3.UP) < 0.7


func _prop_visual() -> Node3D:
	if possessed_type == "" or visual_root.get_child_count() == 0:
		return null
	var v := visual_root.get_child(visual_root.get_child_count() - 1) as Node3D
	return null if v.is_queued_for_deletion() else v


func _update_prop_pose(delta: float, steady: bool) -> void:
	var v := _prop_visual()
	var moved := global_position - _last_pose_pos
	_last_pose_pos = global_position
	if v == null:
		_tumble = Basis()
		_tip_left = 0.0
		return
	var h := PropLib.height(possessed_type)
	var centre := Vector3(0.0, h * 0.5, 0.0)
	if steady:
		# right it, and keep it upright
		_tip_left = 0.0
		_tumble = _tumble.slerp(Basis(), minf(1.0, delta * 7.0)).orthonormalized()
	elif _tip_left > 0.0:
		var step := minf(_tip_left, delta * 5.0)
		_tumble = (Basis(_tip_axis, step) * _tumble).orthonormalized()
		_tip_left -= step
	else:
		var flat := Vector3(moved.x, 0.0, moved.z)
		var dist := flat.length()
		var round := bool(PropLib.TYPES.get(possessed_type, {}).get("round", false))
		if dist > 0.001 and dist < 2.0 and (round or is_tipped()):
			var local := visual_root.global_transform.basis.inverse() * (flat / dist)
			var axis := Vector3.UP.cross(Vector3(local.x, 0.0, local.z)).normalized()
			var r := PropLib.half_width(possessed_type) if round else minf(PropLib.half_width(possessed_type), h * 0.5)
			_tumble = (Basis(axis, dist / maxf(r, 0.05)) * _tumble).orthonormalized()
		elif dist <= 0.001 and is_on_floor():
			# (Ted, Nov 28: a barrel landed at an angle and stayed that way. Standing still, it comes to rest
			# the way the real thing would: upright, or flat on its side.)
			_tumble = _tumble.slerp(settled(possessed_type, _tumble), minf(1.0, delta * 7.0)).orthonormalized()
	# rest on whatever part of it is lowest now (bumps and corners lift it as it goes over)
	var lift := 0.0
	if not _tumble.is_equal_approx(Basis()):
		var low := INF
		for q in _hull(v):
			low = minf(low, (_tumble * (q - centre) + centre).y)
		lift = -low if low < INF else 0.0
	_pose_lift = lerpf(_pose_lift, lift, minf(1.0, delta * 20.0))
	v.transform = Transform3D(_tumble, centre - _tumble * centre + Vector3.UP * _pose_lift)


# The nearest way a prop leaning like `b` can lie at rest. A ball rests any way up. A barrel (round, but not a
# ball) stands if it leans less than the angle at which it would topple, else lies on its side. A box rests
# on whichever face is nearest the ground.
static func settled(type_name: String, b: Basis) -> Basis:
	return PropLib.rest_basis(type_name, b)


func _hull(v: Node3D) -> PackedVector3Array:
	if _hulls.has(possessed_type):
		return _hulls[possessed_type]
	var pts := PackedVector3Array()
	var inv := v.global_transform.affine_inverse()
	for c in v.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.mesh == null or not mi.visible:
			continue
		var xf := inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var stride := maxi(1, verts.size() / 120)
			for i in range(0, verts.size(), stride):
				pts.append(xf * verts[i])
	if pts.is_empty():
		var hw := PropLib.half_width(possessed_type)
		var hh := PropLib.height(possessed_type)
		for x in [-hw, hw]:
			for y in [0.0, hh]:
				for z in [-hw, hw]:
					pts.append(Vector3(x, y, z))
	_hulls[possessed_type] = pts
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


func pull_to(target: Vector3, seconds := 1.0) -> void:
	_let_go()
	_pull_target = target
	_pull_time = seconds
	clear_dash()


# ---- Ledge grab (angels) ----
# In the air, pushing into a wall whose top edge your hands could reach: grab it
# and pull yourself up onto it.
const LEDGE_REACH := 0.55       # how far above your head your hands reach
const MANTLE_TIME := 0.35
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
	var h := Bodies.height_for(role)
	var space := get_world_3d().direct_space_state
	# Feel for the top of the wall, just past its face, from hand height down to the waist.
	var over := feet - wall_n * 0.45
	var q := PhysicsRayQueryParameters3D.create(over + Vector3.UP * (h + reach), over + Vector3.UP * (h * 0.45), 1)
	q.exclude = [get_rid()]
	var top := space.intersect_ray(q)
	if top.is_empty() or top["normal"].y < 0.7:
		return
	var land: Vector3 = top["position"]
	if land.y - feet.y < 0.4:
		return   # that's just a step
	# Room to stand up there?
	var room := PhysicsRayQueryParameters3D.create(land + Vector3.UP * 0.05, land + Vector3.UP * (h + 0.1), 1)
	room.exclude = [get_rid()]
	if not space.intersect_ray(room).is_empty():
		return
	# The way up and over must be open (Ted, Dec 6: a flying dash pulled him through the chapel's roof, and through a
	# wall into an upstairs room). The feel for a ledge reaches past the wall's face, which through a wall is the room
	# behind it: its floor looked like a ledge, and the pull-up (which goes through anything) took him there. So:
	# nothing over our head on the way up, and nothing between us and the ledge at its height (a wall that carries
	# on upward, a roof).
	var climb := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * (h * 0.9), Vector3(feet.x, land.y + h * 0.9, feet.z), 1)
	climb.exclude = [get_rid()]
	var across := PhysicsRayQueryParameters3D.create(Vector3(feet.x, land.y + 0.25, feet.z), land + Vector3.UP * 0.25, 1)
	across.exclude = [get_rid()]
	if not space.intersect_ray(climb).is_empty() or not space.intersect_ray(across).is_empty():
		return
	clear_dash()
	_dash_grab = 0.0
	_mantle_from = feet
	_mantle_to = land + Vector3.UP * 0.05 - wall_n * 0.15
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
	return (role == "angel" or possessed_type == "") and not flying and not frozen and _pull_time <= 0.0 \
			and _dash_time <= 0.0 and _mantle_time <= 0.0 and not _stomping


func _let_go() -> void:
	if not _ladder.is_empty():
		_ladder_cool = 0.35
	_ladder = {}
	_mount_geo = {}


func _body_radius() -> float:
	if shape_node and shape_node.shape is CapsuleShape3D:
		return (shape_node.shape as CapsuleShape3D).radius
	return Bodies.BODY_RADIUS * Bodies.scale_for(role)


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
	var room := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 0.1, to + Vector3.UP * Bodies.height_for(role), 1)
	room.exclude = [get_rid()]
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
	var h := Bodies.height_for(role)
	var space := get_world_3d().direct_space_state
	var top: Vector3 = g["top"]
	for d: float in g["exits"]:
		var p: Vector3 = top - (g["n"] as Vector3) * d
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 0.9, 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
			continue
		var land: Vector3 = hit["position"]
		if land.y < top.y - 0.8 or land.y > top.y + 0.95:
			continue
		var room := PhysicsRayQueryParameters3D.create(land + Vector3.UP * 0.05, land + Vector3.UP * (h + 0.05), 1)
		room.exclude = [get_rid()]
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
var door_hint := ""          # for the HUD: "open" / "shut" (what E would do to the door in reach) / ""
var _door_hint_left := 0.0


func _door_target() -> Node:
	var tree := get_tree()
	if tree == null or tree.get_nodes_in_group("door").is_empty():
		return null
	var hit := _aim_ray(spring.spring_length + DoorLeaf.REACH + 0.6)
	var aim_pt = hit["position"] if not hit.is_empty() else null
	var aim_col = hit["collider"] if not hit.is_empty() else null
	var h := PropLib.height(possessed_type) if possessed_type != "" else Bodies.height_for(role)
	var chest := global_position + Vector3.UP * h * 0.6
	var only_aimed := possessed_type != "" and PropAnims.can_animate(possessed_type)
	return DoorLeaf.pick(tree, chest, aim_pt, aim_col, only_aimed)


func try_door() -> bool:
	var door := _door_target()
	if door == null:
		return false
	if net_mode == "":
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
	return "shut" if door.open else "open"


# A bouncy flung us upward. (Returns whether it took: frozen players don't bounce.)
func bounce(up_speed: float) -> bool:
	if frozen:
		return false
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
func teleport_to(pos: Vector3) -> void:
	global_position = pos + Vector3.UP * 0.05
	velocity = Vector3.ZERO
	clear_dash()
	_mantle_time = 0.0
	_let_go()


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
			point = global_position + _dash_dir * tuning["dash_speed"] * GameRules.f("dash_speed") * tuning["dash_time"]
		"vacuum":
			point = origin + dir
		"leap":
			# Holy Leap's key: only works in the air (its jumps are just your ordinary jump, much higher).
			# Cloud Stomp: slam straight down from right where you are; the stomp lands in _physics_process.
			if is_on_floor() or _stomping or _pull_time > 0.0:
				return false
			_stomping = true
			point = Vector3(global_position.x, _leap_peak, global_position.z)
		"kick":
			origin = pivot.global_position     # reach is measured from us, not the camera
			Effects.swing(get_parent(), origin - Vector3.UP * 0.8, dir)
		"fire", "fear":
			hatred -= Skills.hatred_cost(id)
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


# The host / practice game approved a possession: we ARE that prop now, exactly
# where it stood. No puff: possessing is meant to be sneaky.
func become_possessed(type_name: String, pos: Vector3, yaw: float, index: int) -> void:
	possessed_index = index
	possessed_type = type_name
	var cam_from := pivot.global_position
	global_position = pos
	velocity = Vector3.ZERO
	_apply_form()
	# Keep looking where we were looking; only the prop keeps its own facing.
	visual_root.rotation.y = wrapf(yaw - rotation.y, -PI, PI)
	# And glide the camera over to the new prop instead of jumping there.
	var cam_to := pivot.position
	pivot.global_position = cam_from
	var tw := create_tween()
	tw.tween_property(pivot, "position", cam_to, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	form_changed.emit()


# ---- Power-ups we're holding ----
var powerups := {}            # kind -> seconds left
var sense_alarm := false      # Cherub Sense: the host says a demon is close to us
signal powerup_taken(kind)


func apply_powerup(kind: String) -> void:
	if kind == "vanish":
		vanish_time = Skills.VANISH_TIME * GameRules.f("vanish_time")
	if kind == "quick_skills":
		skill_cd.clear()   # all your skills ready right now, so none of the power-up is wasted on a cooldown
	powerups[kind] = PowerUps.duration(kind)
	powerup_taken.emit(kind)


# Running into things shoves them (Ted, Nov 18: "everything in the game can collide"). A loose prop, or a
# demon disguised as one: both get shoved the same way, so a prop that won't budge never gives a demon away.
const BUMP_MIN := 1.5        # m/s into it before it counts (just leaning on something does nothing)
const BUMP_SHARE := 0.8      # share of that speed passed on as a shove (first guess)
var _bump_ready := {}        # thing -> time it can be bumped again


func _check_bumps(before: Vector3) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var thing := col.get_collider()
		var n := col.get_normal()
		if thing == null or absf(n.y) > 0.5:
			continue   # floors and ceilings don't count
		var is_prop: bool = thing.is_in_group("prop") and thing.has_meta("prop_index")
		var disguised: bool = str(thing.get("form")) not in ["", "<null>"] or str(thing.get("prop_type")) not in ["", "<null>"]
		if not is_prop and not disguised:
			continue
		var into := -Vector3(before.x, 0.0, before.z).dot(Vector3(n.x, 0.0, n.z).normalized())
		if into < BUMP_MIN or t < _bump_ready.get(thing, 0.0):
			continue
		_bump_ready[thing] = t + 0.35
		var push := -Vector3(n.x, 0.0, n.z).normalized() * into * BUMP_SHARE
		bumped.emit(thing, push)
	if _bump_ready.size() > 40:
		_bump_ready.clear()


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
var _pivot_base := 0.0
const STEP_HEIGHT := 0.5          # walk straight up stairs, curbs and ledges this high (structures only; first guess)
var _slip_cooldown := 0.0
const ICE_GRIP := 0.12            # ice: this much of the normal grip (first guess)
const ICE_STOP := 0.65            # ...and only this much of that for stopping or turning (Nov 24: slipperier; first guess)
const ICE_SLIP_SPEED := 6.0       # turning back on yourself faster than this on ice: you slip and fall
const ICE_FALL_TIME := 0.9        # ...and lie there this long
var _struck_down := false


# Walking into a stair, curb or low ledge (Ted, Nov 20): if it's part of the map (not a prop or a
# player) and there's room on top, step up onto it instead of stopping.
func _try_step_up(wanted: Vector3, delta: float) -> void:
	var blocker = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		# (anything too steep to walk up counts: bevelled edges like the city roofs' rims meet the
		# capsule's round bottom at a slant, not straight on, and used to block you for good)
		if c.get_normal().y < cos(floor_max_angle) - 0.02:
			blocker = c.get_collider()
	if blocker == null or not blocker is StaticBody3D or (blocker as Node).is_in_group("prop"):
		return   # props and players still block us
	var flat := Vector3(wanted.x, 0.0, wanted.z)
	var ahead := flat.normalized() * maxf(flat.length() * delta, 0.2)
	var xf := global_transform
	if test_move(xf, Vector3.UP * STEP_HEIGHT):
		return   # no headroom
	var up_xf := xf.translated(Vector3.UP * STEP_HEIGHT)
	if test_move(up_xf, ahead):
		return   # still blocked up there: too tall to step onto
	var over := up_xf.translated(ahead)
	var land := KinematicCollision3D.new()
	if not test_move(over, Vector3.DOWN * (STEP_HEIGHT + 0.05), land):
		return   # nothing to stand on
	if land.get_normal().y < 0.7:
		# the round bottom may have caught the edge itself: check straight down for flat ground instead
		var q := PhysicsRayQueryParameters3D.create(over.origin, over.origin + Vector3.DOWN * (STEP_HEIGHT + 1.2))
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
			return   # nothing flat to stand on
	var dest := over.origin + land.get_travel()
	var rise := dest.y - global_position.y
	if rise < 0.02:
		return
	global_position = dest
	velocity.x = wanted.x
	velocity.z = wanted.z
	_step_lift = maxf(_step_lift - rise, -STEP_HEIGHT)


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
	feared = maxf(feared, clampf(seconds, 0.0, Skills.FEAR_TIME * GameRules.f("fear_time")))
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


func _ghostly(on: bool) -> void:
	if on == _ghost_on:
		return
	_ghost_on = on
	for n in visual_root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if on:
			# (kept in a list: most model parts have no material of their own, and storing "nothing" stores
			# nothing at all, so they used to stay ghostly on your own screen after the invisibility ran out)
			g.set_meta("own_material", [g.material_override])
			g.material_override = ghost_material()
		elif g.has_meta("own_material"):
			g.material_override = (g.get_meta("own_material") as Array)[0]
			g.remove_meta("own_material")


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
		sprint_stamina = maxf(sprint_stamina - SPRINT_DRAIN * delta, 0.0)
		_sprint_regen_wait = SPRINT_REGEN_DELAY
		if sprint_stamina <= 0.0:
			_sprint_exhausted = true
	elif _sprint_regen_wait > 0.0:
		_sprint_regen_wait -= delta
	else:
		sprint_stamina = minf(sprint_stamina + SPRINT_REGEN * GameRules.f("angel_sprint" if role == "angel" else "demon_sprint") * delta, SPRINT_MAX)


func _update_throw_stamina(delta: float) -> void:
	if _throw_regen_wait > 0.0:
		_throw_regen_wait -= delta
	elif burning <= 0.0:   # no refilling while standing in demon fire
		throw_stamina = minf(throw_stamina + THROW_REGEN * throw_regen_multiplier * GameRules.f("throw_regen") * delta, THROW_STAMINA_MAX)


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
	# Third person: the camera's height lags a little behind sudden small changes.
	if not first_person[role]:
		var y := global_position.y
		_cam_y = y if absf(_cam_y - y) > 1.5 else lerpf(_cam_y, y, minf(delta * 12.0, 1.0))
		spring.position.y = clampf(_cam_y - y, -0.5, 0.5)
	else:
		_cam_y = global_position.y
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
			child.material_overlay = material
		_apply_outline(child, material)


# Ray straight out of the camera (the crosshair), ignoring ourselves.
func _aim_ray(reach: float, also_skip: Array = []) -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * reach
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)   # world only, not the invisible map bounds
	var skip := [get_rid()]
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
	force_possess(hit["collider"].get_meta("prop_type"))
	return true


func _leave_possessed() -> void:
	if possessed_index >= 0:
		possessed_index = -1
		released_possessed.emit()


# Become a copy of this prop type (named before possess/transform were split).
func force_possess(type_name: String) -> void:
	if fuse_lit:
		return   # (the fuse is lit: you're going up with it)
	if not _make_room(PropLib.make_shape(type_name), PropLib.height(type_name), false):
		no_room.emit()
		return
	_leave_possessed()
	possessed_type = type_name
	_apply_form()
	Effects.puff(get_parent(), global_position + Vector3.UP * 0.5, Color(0.8, 0.1, 0.1, 0.8))
	form_changed.emit()


func unpossess() -> void:
	if possessed_type == "" or fuse_lit:
		return
	if not _make_room(Bodies.make_shape(role), Bodies.height_for(role)):
		no_room.emit()
		return
	_leave_possessed()
	possessed_type = ""
	_apply_form()
	Effects.puff(get_parent(), global_position + Vector3.UP * 0.8, Color(0.8, 0.1, 0.1, 0.8))
	form_changed.emit()


# Room to change shape right here? (Playtest, Nov 26: an apple under a table changed back into a demon and
# was stuck inside the table.) The new shape, standing where we are, mustn't overlap anything solid. It's
# lifted a few cm so the floor we stand on doesn't count; other players don't count, but furniture does.
const FIT_LIFT := 0.05


# props_block: false when copying a prop (we're standing right beside the one we copied, and a copy
# brushing against furniture just gets nudged aside), true when growing back into a demon.
# Room here, or a step away (up to NUDGE m, with a clear line to it so never through a wall)? Moves us there.
const NUDGE := 0.5


func _make_room(shape: Shape3D, height: float, props_block := true) -> bool:
	if _fits(shape, height, props_block, global_position):
		return true
	var space := get_world_3d().direct_space_state
	for d: float in [0.15, 0.3, NUDGE]:
		for k in 8:
			var a := TAU * k / 8.0
			var to := global_position + Vector3(cos(a), 0.0, sin(a)) * d
			if not _fits(shape, height, props_block, to):
				continue
			var mid := Vector3.UP * minf(height * 0.5, 0.5)
			var ray := PhysicsRayQueryParameters3D.create(global_position + mid, to + mid + (to - global_position).normalized() * 0.3, collision_mask, [get_rid()])
			if not space.intersect_ray(ray).is_empty():
				continue
			global_position = to
			return true
	return false


# Crouching (the sneak key) makes your own body shorter, on the ground and in the air, so you can jump
# under a low overhang or duck through a low gap (Ted, Nov 27: "a crouch while jumping"). Only out of
# disguise: props keep their size. You stand back up as soon as there's room over your head.
const CROUCH_SHARE := 0.62
var crouched := false


func _update_crouch() -> void:
	var want := sneaking and possessed_type == ""
	if want == crouched:
		return
	if not want and not _fits(Bodies.make_shape(role), Bodies.height_for(role), true, global_position):
		sneaking = true   # no room to stand: stay down (and sneaking-slow) until there is
		return
	_set_crouched(want)


func _set_crouched(on: bool) -> void:
	crouched = on
	if possessed_type != "":
		return
	var cap := Bodies.make_shape(role)
	var full := cap.height
	if on:
		cap.height = maxf(full * CROUCH_SHARE, cap.radius * 2.0 + 0.05)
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
	q.exclude = [get_rid()]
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


# 1 = a random taunt (never the signature), 2 = your signature taunt.
func taunt(signature: bool) -> bool:
	if _taunt_cooldown > 0.0:
		return false
	var taunt_name: String = Taunts.signature(role) if signature else Taunts.pick_random(role, last_taunt)
	if not signature:
		last_taunt = taunt_name
	voice.stream = Taunts.stream(taunt_name)
	voice.pitch_scale = randf_range(0.96, 1.04) * Taunts.pitch(taunt_name)
	voice.play()
	_taunt_cooldown = TAUNT_COOLDOWN
	taunted.emit(taunt_name)
	return true


# The host made us taunt (we sat still too long as a demon). The host tells everyone else.
func forced_taunt(taunt_name: String) -> void:
	last_taunt = taunt_name
	voice.stream = Taunts.stream(taunt_name)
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
	_anim_cd = PropAnims.COOLDOWN
	anim_presses += 1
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
	if stunned > 0.0 or aim_forfeit():
		return false
	if _throw_cooldown > 0.0 or throw_stamina < throw_cost():
		return false
	_throw_strength = clampf(throw_stamina / (THROW_STAMINA_MAX * WEAK_THROW_BELOW), 0.0, 1.0)
	throw_stamina -= throw_cost()
	_throw_regen_wait = THROW_REGEN_DELAY
	_shoot()
	return true


func _shoot() -> void:
	var p := Projectile.new()
	p.color = Blessings.color(blessing)   # before add_child: its glow is built on entering the world
	p.kind = blessing
	p.visual_only = net_mode == "client"  # joined players only show throws; the host decides hits
	get_parent().add_child(p)
	var forward := -camera.global_transform.basis.z
	# In third person, start the throw at the angel's hand height, not back at the camera.
	# Either way, aim at whatever is under the crosshair.
	var start := camera.global_position + forward * 0.6
	var direction := forward
	if not first_person[role]:
		start = global_position + Vector3.UP * 1.4 + forward * 0.6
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
	if role == "angel":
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


var _pinned_by := {}   # bodies we're letting pass through because they were on our head


func _is_someone(n: Object) -> bool:
	return n.get("eid") != null or n.get("life") != null or n.get("cherub_id") != null


# Once whoever was on our head is clear of us, we can bump into them again.
func _unpin() -> void:
	for n in _pinned_by.keys():
		if not is_instance_valid(n):
			_pinned_by.erase(n)
			continue
		var off: Vector3 = n.global_position - global_position
		if Vector2(off.x, off.z).length() > 1.4 or off.y > 3.0 or off.y < -1.0:
			remove_collision_exception_with(n)
			_pinned_by.erase(n)


signal hatred_bonus(amount, reason)


# The host (or practice game) says we were naughty: have some Hatred.
func add_hatred(amount: float, reason: String) -> void:
	if role != "demon":
		return
	hatred = clampf(hatred + amount, 0.0, HATRED_MAX)
	hatred_bonus.emit(amount, reason)


# Which way our body or prop faces, as everyone else should see it.
func shown_yaw() -> float:
	return rotation.y + visual_root.rotation.y


func cycle_blessing() -> void:
	var kinds := Blessings.names()
	blessing = kinds[(kinds.find(blessing) + 1) % kinds.size()]
