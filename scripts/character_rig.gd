# Plays a character's animations from how it's moving (works the same for your own body, other
# players and bots: it just watches where it is each frame). Idle, walk, run, in the air, flying
# (wings spread), and one-off actions (throw, cheer, hit) on request.
extends Node3D

const LOOPING := ["Idle", "Walking_A", "Running_A", "Sprinting", "Jump_Idle", "Unarmed_Idle"]
const SneakGait = preload("res://scripts/sneak_gait.gd")
const TravelTurn = preload("res://scripts/travel_turn.gd")
const ThrowLayer = preload("res://scripts/throw_layer.gd")
# (these two are small, but read as the first body came in they waited 0.2 s for whatever the workers were reading: Dec 26)
const CrouchModifier = preload("res://scripts/crouch_modifier.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const HeadLook = preload("res://scripts/head_look.gd")
static var Rides: GDScript:   # (what a turning deck carries a rider by: carried_velocity)
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides
# (all one cycle: they cross-fade in step. "Sprinting" only tall bodies have: scripts/run_gait.gd)
const GAITS := ["Walking_A", "Running_A", "Sprinting", "Sneaking"]

# Leg pacing (Ted, Dec 6: "the leg motion of the new taller models does not match actual progress"). Walking_A and
# Running_A play at the rate that moves a planted foot back exactly as fast as the body goes forward. How fast a
# planted foot moves back at rate 1 is worked out once per kind of body from the animation itself (_stride): so it
# follows the tall rig's long legs, a gown that shortens the swing (scripts/tall/gown_modifier.gd), the crouch, and a
# demon's 60% size. The rates stop at these (times a small body's quicker natural cadence, _cadence): past them the
# legs would be a blur, so the feet slide a little instead. Walk or run: whichever is nearer its own natural pace.
const WALK_RATES := Vector2(0.5, 2.2)
const RUN_RATES := Vector2(0.5, 2.4)
# Sneaking (Ted, Dec 6: it "looks more like sprinting"): its own long-reaching gait (scripts/sneak_gait.gd), played
# no faster than this (it was the crouched walk at up to 2.6 x cadence: 2.4 to 3.3 leg cycles a second, quicker than
# the run's 2.6). The feet slide a little at full sneaking speed on short legs: calm beats planted.
const SNEAK_RATES := Vector2(0.4, 1.4)
# A tall body sprints (its own long-reaching gait, scripts/run_gait.gd) once its run would have to play faster than this
# (times _cadence): Shift speed for an angel, about the plain run speed for a small demon, whose legs are short.
const SPRINT_RATE := 2.0
const RATE_EASE := 8.0             # how quickly the rate follows the speed (per second)
# Travelling sideways or backward (Ted, Dec 6: "Whether strafing, going forward, or going backward, it just isn't
# smooth looking motion right now"): the hips turn toward the way the body is going, the back turns the shoulders square
# again (scripts/travel_turn.gd), and mostly backward the gait plays backward (a backpedal) with the hips turned toward
# the backward direction. Pace still comes from the ground speed, so the planted foot stays planted either way.
const BACK_IN := deg_to_rad(112.0)  # travelling further round than this from straight ahead: backpedal...
const BACK_OUT := deg_to_rad(68.0)  # ...until it comes back inside this (no flicking to and fro at a sideways strafe)
const TURN_EASE := 9.0             # how quickly the hips follow (per second)
const FOOT_DOWN := 0.04            # a foot within this of its lowest (KayKit units) is planted
static var stride_samples := 128   # poses a cycle (the run only touches down for a moment)
static var _strides := {}          # body kind + animation -> planted foot's speed back at rate 1 (skeleton units/s)

# Wings (Ted, Dec 6: they should flap "like wings... bird-like... all wings everywhere"): scripts/wing_motion.gd folds,
# beats, glides and bursts them, from the motion worked out here (and skins tagged wing meshes onto little skeletons).
const WingMotion = preload("res://scripts/wing_motion.gd")

# The Flying Dash's punch (Ted, Dec 7: "a solid punch to occur during the peak of the dash"): scripts/dash_punch.gd.
# Asked for by name like any one-off ("Dash_Punch", first in player.DASH_ANIMS), but timed so the fist is fully out in
# the middle of the burst. Your own body throws it the moment you dash. Anyone else's (the host's fx "act" asks for it
# as the dash is approved) waits for the burst of speed to show in the motion it sees, so it lands mid-burst there too.
const DashPunch = preload("res://scripts/dash_punch.gd")
const FastFlight = preload("res://scripts/fast_flight.gd")
const HoverFlap = preload("res://scripts/hover_flap.gd")
const HoundForm = preload("res://scripts/hound_form.gd")
const PUNCH_FAST := 15.0           # m/s: the burst of speed a dash shows (walking 6, sprinting 9.6, a dash 22)
const PUNCH_WAIT := 0.4            # seconds someone else's punch waits for that burst before it is thrown anyway
const PUNCH_LATE := 0.12           # seen late: it starts at most this far in, so the strike itself still shows
const PUNCH_SEEN := 0.06           # how long after a burst starts the smoothed motion here shows it (_vel's easing)
const PUNCH_BURST := 0.4           # the burst's length when nothing says otherwise (player.gd tuning dash_time)

var anim: AnimationPlayer
var wings: Node3D
var role := "angel"
var flying := false              # set by whoever owns it (demons flying)
var fast_flight := false         # ...at a run (fast_flight.gd)
var hound := false               # a demon on all fours (hound_form.gd)
var hovering := false            # an angel flapping for dear life (hover_flap.gd)
var wings_open := false          # the Wardrobe's: a demon's wings spread to be seen (in the game they shut standing still)
var look := Vector2.ZERO         # where they look, against the way the body faces: up (radians), round to the left. Angels only (head_look.gd)
var _looks: HeadLook
var crouching := false           # sneaking: knees bent, low and leaning (crouch_modifier.gd)
var _crouch: Node
const CROUCH_QUICK := 14.0       # down, or up again, in a fourteenth of a second (Ted: "occur more quickly so you can look like you're dancing almost"; it was a fifth). First guess
var tall := false                 # a tall body (scripts/tall_rig.gd): set before setup()
var tall_body: Script = null      # its script (scripts/tall/), which may bring its own crouch
var _sk: Skeleton3D
var _own := [{}, {}]      # (_measure's answers for this body) standing, crouched: animation name -> [the animation, its stride]
var _hip_rest := -1.0     # the hips' height at rest (_cadence; -1: not looked up yet)
var _last := Vector3.ZERO
var _speed := 0.0
var _rel := Vector2.ZERO           # the flat movement relative to a turning deck under it, smoothed (a vector, so a steady carry cancels)
var _air := 0.0
var _playing := ""
var _action_until := 0.0
var _rate := 1.0                   # the walk / run's playback rate
var _turn: Node                    # travel_turn.gd: the hips toward the way the body travels
var _over: ThrowLayer              # the throw, over the running legs
var _yaw := 0.0                    # its turn now (radians, skeleton space)
var _back := false                 # backpedalling
var _wm = null                     # the wings' motion (wing_motion.gd), if it has wings
# motion, as seen from here (smoothed: someone else's body moves in 20-a-second steps)
var _vel := Vector3.ZERO
var _vy_was := 0.0
var _ay := 0.0                     # vertical acceleration: about -13 to -20 in the air, about 0 on the ground
var _rising := false               # someone else's body on its way up from a launch
# the dash punch
var _lean = null                   # DashPunch.Lean: the body turned toward the way the dash goes
var _punch_wait := -1.0            # when someone else's punch was asked for (waiting for the burst), else -1
var _punch_burst := PUNCH_BURST
var _punch_rate := 1.0
var _fast := false                 # in a burst of speed
var _fast_at := -100.0             # ...since when
var _calm := 0.0                   # the speed, slowly followed (a dash from the last one's momentum still jumps above it)


# A body still being built in the background (scripts/body_builder.gd): this rig shows a stand-in until then, then
# takes the finished body's place (adopt) and says so.
signal body_ready
var pending := ""                  # the look it waits for ("" once it has its body)


func adopt(built: Node3D) -> void:
	for c in get_children():
		if c.has_meta("stand_in"):
			remove_child(c)
			c.queue_free()
	tall = built.get("tall")
	tall_body = built.get("tall_body")
	if built.has_meta("setup"):
		set_meta("setup", built.get_meta("setup"))
	for c in built.get_children():
		built.remove_child(c)
		add_child(c)
	built.free()


func setup(player: AnimationPlayer, wing_node: Node3D, team: String) -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		# (built in the background, scripts/body_builder.gd: the animation libraries are shared with every body in the
		# game, so this waits for Characters.finish on the main thread)
		set_meta("setup", [player, wing_node, team])
		return
	anim = player
	wings = wing_node
	role = team
	_own = [{}, {}]
	_hip_rest = -1.0
	for n in LOOPING:
		# (only when it isn't already: setting it tells every body sharing that animation to re-read it)
		if anim.has_animation(n) and anim.get_animation(n).loop_mode != Animation.LOOP_LINEAR:
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	SneakGait.add(anim, tall)
	DashPunch.add(anim)
	FastFlight.add(anim)
	HoverFlap.add(anim)
	HoundForm.add(anim)
	var sk = anim.get_parent().find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty():
		_sk = sk[0]
		if anim.has_animation(ThrowLayer.CLIP):
			_over = ThrowLayer.new()
			_over.anim = anim
			_over.active = false
			_sk.add_child(_over)
			_sk.move_child(_over, 0)   # (first: as if the animation itself had posed it)
		_crouch = CrouchModifier.new()
		if tall:
			load("res://scripts/tall_rig.gd").crouch(_crouch, tall_body)
		elif team == "demon":
			_crouch.head_scale = 1.25
		_sk.add_child(_crouch)
		_turn = TravelTurn.new()   # (after the crouch: it turns the pose the crouch has bent)
		_sk.add_child(_turn)
		if team == "angel":
			_looks = HeadLook.new()
			_looks.active = false
			_sk.add_child(_looks)
		_lean = DashPunch.Lean.new()   # (last: it turns the whole posed body)
		_sk.add_child(_lean)
		# a mouth that opens and closes standing about (scripts/mouth_rig.gd), if the body registered one
		if _sk.has_meta("mouth") and not (_sk.get_meta("mouth") as Array).is_empty():
			add_child(MouthRig.new(_sk.get_meta("mouth"), get_instance_id()))
	if wings:
		_wm = WingMotion.new(self, wings)
	_play("Idle", 0.0)


func _ready() -> void:
	_last = global_position
	# (after the AnimationPlayer: the chest pose read for the wings is this frame's, not the last one's)
	process_priority = 10


func _play(name: String, blend := 0.2) -> void:
	if anim == null or name == _playing or not anim.has_animation(name):
		return
	# Walk <-> run <-> sneak: the new one picks up at the same point of the stride, so the legs cross-fade in step.
	var gait := GAITS
	var phase := -1.0
	if _playing in gait and name in gait and anim.current_animation == _playing and anim.current_animation_length > 0.0:
		phase = anim.current_animation_position / anim.current_animation_length
	_playing = name
	anim.play(name, blend)
	if phase >= 0.0:
		anim.seek(phase * anim.current_animation_length)
	if not name in gait:
		anim.speed_scale = 1.0


# A one-off: "Throw", "Cheer", "Hit_A", "Spellcast_Shoot"...
# The first of these it knows (packs name their punches differently).
func play_first(names: Array, seconds := 0.7) -> void:
	for n in names:
		if anim != null and anim.has_animation(n):
			play_action(n, seconds)
			return


func play_action(name: String, seconds := 0.7) -> void:
	if anim == null or not anim.has_animation(name):
		return
	if name == DashPunch.NAME:
		dash_punch()
		return
	if name == ThrowLayer.CLIP and _over:
		var again := seconds <= ThrowLayer.QUICK and _over.throwing()   # (one after the other, standing: the arm alone, which goes back for the next without a jump)
		_over.start(seconds)
		if _on_the_move() or again:
			_over.over = true
			if again:
				_action_until = 0.0
			return   # (_process lays it over whatever the legs do)
	_playing = name
	anim.speed_scale = 1.0
	if name == ThrowLayer.CLIP and seconds <= ThrowLayer.QUICK:   # (the hand whips forward at once: throw_layer.gd)
		anim.play(name, ThrowLayer.QUICK_IN, ThrowLayer.RATE)
		anim.seek(ThrowLayer.DRAWN)
	else:
		anim.play(name, 0.08)
	_action_until = Time.get_ticks_msec() / 1000.0 + seconds


# Are the legs busy (walking, running, in the air)?
func _on_the_move() -> bool:
	return _speed > 0.4 or flying or _air > 0.2


# The Flying Dash's punch, timed so the fist is fully out halfway through a burst `burst` seconds long. now: your own
# dash, starting this moment; otherwise someone else's, thrown when their burst of speed shows here.
func dash_punch(burst := PUNCH_BURST, now := false) -> void:
	if anim == null or not anim.has_animation(DashPunch.NAME):
		return
	_punch_burst = burst if burst > 0.05 else PUNCH_BURST
	if now:
		_punch_wait = -1.0
		_throw_punch(0.0)
	else:
		_punch_wait = Time.get_ticks_msec() / 1000.0
		if _fast and _punch_wait - _fast_at > 0.5:
			_fast = false   # (still going fast from something before: this dash's own burst is still to show)


func _throw_punch(late: float) -> void:
	_punch_wait = -1.0
	_punch_rate = clampf(DashPunch.STRIKE / (_punch_burst * 0.5), 0.5, 2.0)
	_playing = DashPunch.NAME
	anim.play(DashPunch.NAME, 0.06)
	anim.speed_scale = _punch_rate
	var into := clampf(late, 0.0, PUNCH_LATE) * _punch_rate
	if into > 0.0:
		anim.seek(into)
	_action_until = Time.get_ticks_msec() / 1000.0 + (DashPunch.LENGTH - into) / _punch_rate
	if _lean:
		_lean.aim = _dash_aim(Quaternion.IDENTITY)


# The turn from straight ahead to the way the body is going (skeleton space), if it is going fast enough to tell.
func _dash_aim(otherwise: Quaternion) -> Quaternion:
	if _sk == null or _vel.length() < 6.0:
		return otherwise
	var d := (_sk.global_basis.orthonormalized().inverse() * _vel).normalized()
	var yaw := clampf(atan2(d.x, d.z), -deg_to_rad(135.0), deg_to_rad(135.0))   # (the skeleton faces +Z)
	var up := clampf(asin(clampf(d.y, -1.0, 1.0)), -deg_to_rad(60.0), deg_to_rad(70.0))
	return Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, -up)


# The punch's lean toward the dash: in with the wind-up, held through the strike, out as it goes back to flying.
func _punch_lean(delta: float) -> void:
	if _lean == null:
		return
	var t := -1.0
	if anim.current_animation == DashPunch.NAME:
		t = anim.current_animation_position
	if t < 0.0 and anim.current_animation == FastFlight.NAME:   # (climbing or diving the body goes some of the way with it)
		_lean.amount = move_toward(_lean.amount, 0.6, delta * 2.0)
		_lean.fist = move_toward(_lean.fist, 1.0, delta * 8.0)
		_lean.aim = _lean.aim.slerp(_dash_aim(_lean.aim), 1.0 - exp(-8.0 * delta)).normalized()
		return
	if t < 0.0:
		_lean.amount = move_toward(_lean.amount, 0.0, delta * 6.0)
		_lean.fist = move_toward(_lean.fist, 0.0, delta * 8.0)
		return
	_lean.amount = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.36, 0.64, t))
	_lean.fist = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.46, 0.66, t))
	_lean.aim = _lean.aim.slerp(_dash_aim(_lean.aim), 1.0 - exp(-14.0 * delta)).normalized()


# A wing burst (0..1: about 0.45 a plain jump, 1 a dash or Holy Leap). The rig starts these itself from the motion;
# anything may call it too. A weaker one doesn't cut a stronger one short.
func burst(power: float) -> void:
	if _wm:
		_wm.burst(power)


# Held up on a belt by a wall we don't fit through: it runs on under our feet (player.gd and remote_player.gd ride_waits; Dec 26).
func _waits() -> bool:
	var n := get_parent()
	while n != null and not n.has_method("ride_waits"):
		n = n.get_parent()
	return n != null and n.ride_waits()


func _process(delta: float) -> void:
	if anim == null or delta <= 0.0:
		return
	var pos := global_position
	var move := pos - _last
	_last = pos
	if move.length() > 3.0 + 40.0 * delta:
		move = Vector3.ZERO   # (a teleport, a respawn: not a burst of speed)
		if _wm:
			_wm._floor_y = pos.y
	var seen := Vector2(move.x, move.z) / delta
	_going = _going.lerp(seen, minf(1.0, delta * 20.0))
	# (Sara, Dec 16: on the carousel a rider stood there "running". The deck carries you round, which is movement of the
	# body but not of the legs: the gait is picked from the movement RELATIVE to what is carrying it. A rider standing
	# still is idle, and one walking on the deck walks at their own pace, the way round or against it. The relative
	# movement is smoothed as a vector, so the deck's steady carry cancels instead of leaving ripples in a speed.)
	var ride3: Vector3 = Rides.carried_velocity(get_tree(), pos) if get_tree().has_group("rides") else Vector3.ZERO   # (no ride, no question: the menu stood still for that script)
	if ride3 != Vector3.ZERO and _waits():
		ride3 = Vector3.ZERO
	var ride := Vector2(ride3.x, ride3.z)
	var rel := seen - ride
	_rel = _rel.lerp(rel, minf(1.0, delta * 10.0))
	if ride != Vector2.ZERO:
		_speed = _rel.length()
	else:
		_speed = lerpf(_speed, seen.length(), minf(1.0, delta * 10.0))
	var body := get_parent()
	while body != null and not body is CharacterBody3D:
		body = body.get_parent()
	var own := body is CharacterBody3D
	if own:
		_vel = (body as CharacterBody3D).velocity
	else:
		_vel = _vel.lerp(move / delta - ride3, minf(1.0, delta * 20.0))   # (the deck's carry is not their own going)
	# (clamped: a take-off or landing changes the speed in a single step, and that spike must not outweigh gravity)
	_ay = lerpf(_ay, clampf((_vel.y - _vy_was) / delta, -40.0, 40.0), minf(1.0, delta * 12.0))
	_vy_was = _vel.y
	var across := Vector2(_vel.x, _vel.z).length()
	var grounded: bool
	if own:
		grounded = (body as CharacterBody3D).is_on_floor()
	else:
		# (someone else's: on the way up from a launch (rising faster than any slope would carry it) until near the
		# top, then falling the way things fall, or dropping faster than a slope. This used to be "barely moving up or
		# down", which called a run up or down a hill a jump, and the top of every jump a landing.)
		if _vel.y > 1.2 + 0.3 * across:
			_rising = true
		elif _vel.y < 0.3:
			_rising = false
		grounded = not _rising and _ay > -6.0 and _vel.y > -(1.0 + 0.8 * across)
	grounded = grounded and not hovering
	_air = 0.0 if grounded else _air + delta
	# someone else's dash punch, waiting for their burst of speed to show
	var speed := _vel.length()
	var t_now := Time.get_ticks_msec() / 1000.0
	if not _fast and speed > PUNCH_FAST and speed > _calm + 4.0:
		_fast = true
		_fast_at = t_now
	elif _fast and (speed < PUNCH_FAST * 0.7 or speed < _calm + 2.0):
		_fast = false
	_calm = lerpf(_calm, speed, minf(1.0, delta * 1.5))
	fast_flight = flying and across > (FastFlight.OUT if fast_flight else FastFlight.IN)
	if _punch_wait >= 0.0:
		if _fast and _fast_at > _punch_wait - 0.5:
			_throw_punch(t_now - _fast_at + PUNCH_SEEN)
		elif t_now - _punch_wait > PUNCH_WAIT:
			_throw_punch(0.0)
	if _wm:
		_wm.update(delta, grounded, own, pos)
	if _crouch:
		_crouch.amount = move_toward(_crouch.amount, 1.0 if crouching and not hound and (_air < 0.2 or _tight()) else 0.0, delta * CROUCH_QUICK)
	_mind_your_head(pos, delta)
	if _wm and (_wing_room < INF or _wings_low != null):
		if _wings_low == null:
			_wings_low = load("res://scripts/wing_low.gd").new(_wm)
		_wings_low.update(_wing_room, pos.y, delta)
	if _over:
		_over.over = _on_the_move() or _playing != ThrowLayer.CLIP
		if _over.over and _playing == ThrowLayer.CLIP:
			_action_until = 0.0   # (set off halfway through a throw: the legs go, the arm goes on)
		_over.tick(delta)
		if not _over.over and anim.current_animation == ThrowLayer.CLIP:
			_over.at = anim.current_animation_position   # (in step, should it have to take over)
	var gaiting := false
	if Time.get_ticks_msec() / 1000.0 >= _action_until:
		if hound:
			_play(HoundForm.NAME, 0.12)
			anim.speed_scale = clampf(_speed / HoundForm.AT, HoundForm.SLOWEST, HoundForm.FASTEST)
		elif flying and fast_flight and not _tight():
			_play(FastFlight.NAME, 0.22)
		elif hovering and not _tight():
			_play(HoverFlap.NAME, 0.12)
		elif (flying or _air > 0.2) and not _tight():   # (arms up in the air: not with a floor right over their head)
			_play("Jump_Idle")
		elif _speed > 0.4:
			_pace(delta)
			gaiting = true
		else:
			_play("Idle")
	if _climb_left > 0.0:
		_climb_out(delta, _speed > 1.0)
	_steer(delta, gaiting)
	_punch_lean(delta)
	if _looks:
		_looks.follow(look, 0.0 if anim.current_animation == DashPunch.NAME else 0.3 if _tight() else 1.0, delta)


# A demon climbs up out of the ground as the round begins (arrivals.gd): drawn as far down as it still has to come, arms up, turning a little as it works
# its way out. Only how it is drawn; running off it is out at once.
var _climb_left := 0.0
var _climb_long := 1.0
var _climb_look: Node3D
var _climb_y := 0.0

func emerge(seconds: float) -> void:
	_climb_left = seconds
	_climb_long = maxf(seconds, 0.05)
	_climb_out(0.0, false)


func _climb_out(delta: float, hurry: bool) -> void:
	_climb_left = maxf(_climb_left - delta * (2.5 if hurry else 1.0), 0.0)
	var look := anim.get_parent() as Node3D if anim != null else null
	if look == null:
		return
	if look != _climb_look:   # (its real body may be there only now: adopt)
		_climb_look = look
		_climb_y = look.position.y
	var down := _climb_left / _climb_long
	# (two heaves: the arms and the head out first, a moment's rest, then the rest of it)
	var out := 1.0 - down
	var up := 0.5 * smoothstep(0.0, 0.4, out) + 0.5 * smoothstep(0.52, 1.0, out)
	look.position.y = _climb_y - (1.0 - up) * load("res://scripts/bodies.gd").height_for(role) * 1.25 / maxf(global_basis.get_scale().y, 0.01)
	if down > 0.25 and not hurry:
		_play("Jump_Idle", 0.1)
	if _climb_left <= 0.0:
		look.position.y = _climb_y
		_climb_look = null


# A low ceiling (Ted, Dec 20: on a stack of crates in the Tavern "my head poked out through the floor of the 2nd story,
# and if I jumped, most of my body would pop up"). The body that collides never went through; its look did: hair and
# horns stand taller than it, a body crouched in the air was drawn standing, and a jump throws the arms up. So under a
# low ceiling the look is squashed to fit, feet on the floor (standing in the Tavern: 15% shorter, hardly seen). Every
# screen works this out by itself; nothing is sent. (Standing. A crouching body goes down further instead: _duck.)
const LOOK_TALLER := 1.18          # a look with its hair and horns, against the body that collides (demons' 1.0 to 1.3)
const LOW_LEAST := 0.5
const NET_LAYER := 1 << 22         # (hoop_play.gd: under a volleyball net too)
var low := 1.0                     # how tall it is drawn now (1: as built)
var _tall_y := 0.0                 # the drawn body's own scale


func _mind_your_head(feet: Vector3, delta: float) -> void:
	var look := anim.get_parent() as Node3D
	var body := get_parent()
	while body != null and not body is CollisionObject3D:   # (ours, another player's, a minion's; none in the Wardrobe)
		body = body.get_parent()
	if body == null or look == null or not is_inside_tree():
		return
	_wing_room = INF
	if _crouch != null and (crouching or _crouch.amount > 0.0 or _room < INF):
		_duck(feet, body as CollisionObject3D, look, delta)
		return
	var h: float = load("res://scripts/bodies.gd").height_for(role) * LOOK_TALLER
	var rise := clampf(_vel.y, 0.0, 10.0) * 0.05   # (on the way up: where the head will be in a moment)
	var q := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * h * 0.3, feet + Vector3.UP * (h + rise), 1 | NET_LAYER, [(body as CollisionObject3D).get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var want := 1.0
	if not hit.is_empty() and not hit["collider"] is CharacterBody3D and not hit["collider"] is AnimatableBody3D and not (hit["collider"] as Node).is_in_group("prop"):
		want = clampf((hit["position"].y - feet.y - rise) / h, LOW_LEAST, 1.0)
	_squash(look, want if want < low else move_toward(low, want, delta * 3.0))


func _squash(look: Node3D, to: float) -> void:
	if to == low:
		return
	if low >= 1.0:
		_tall_y = look.scale.y
	low = to
	look.scale.y = _tall_y * low


# Under something low now (drawn shorter, or ducking).
func _tight() -> bool:
	return low < 1.0 or _room < INF


# Crouched under something low (Dec 26: the head went into the wall over a hatch, the face out of its far side, and then the
# whole body was a third shorter from one picture to the next). What is over the way the head goes is seen before the head
# gets there, and the body goes down for it in time, deeper into its crouch (crouch_modifier.gd `room`), and up again behind
# it. Drawn shorter only for what is left when it is all the way down and still too tall.
const DUCK_SOON := 0.4             # it looks this far ahead (seconds)
const DUCK_FAR := Vector2(0.12, 2.6)   # ...but at least and at most so far (m)
const DUCK_RISE := 0.15            # ...and up, on a jump
const WINGS_AT := [Vector2(-0.5, -0.45), Vector2(-0.5, 0.45), Vector2(0.3, -0.5), Vector2(0.3, 0.5), Vector2(0.65, -0.5), Vector2(0.65, 0.5), Vector2(1.0, -0.4), Vector2(1.0, 0.4)]
                                   # ...and up from the wings, so far behind the back and to a side (for a body of 1.7 m)
const WINGS_HOLD := 0.7            # (the body stays down too for what is over them, up to so far behind)
const WINGS_LEAD := 0.25           # (they reach so far ahead of the head: down that much sooner)
const WINGS_STAY := 0.5            # what was seen over them counts until the body has gone this far on (m)
const DUCK_STEP := 0.15            # a look up every so far (thinner than any wall over an opening)
const DUCK_GAP := 0.03             # left between the hair or the crown and whatever is over it (m)
const DUCK_SPEED := 2.0            # how fast it goes down and up (m/s; faster when it has to)
const CROUCHED := 0.62             # (player.CROUCH_SHARE: how tall the body is that has to fit)
var _going := Vector2.ZERO         # the way it moves over the world, whatever moves it (smoothed)
var _room := INF                   # how high over the feet the head may be drawn now (m; INF: nothing low about)
var _room_v := 0.0
var _above := INF                  # what is straight over the feet, so far up (what a standing body has to fit under)
var _wing_room := INF              # ...and the wings
var _wing_lid := INF               # (what is over them where they trail behind the back, and where that was seen)
var _wing_seen := Vector3.INF
var _wings_low = null              # (wing_low.gd: lays them back for it)


func _duck(feet: Vector3, body: CollisionObject3D, look: Node3D, delta: float) -> void:
	var unit := _sk.global_basis.get_scale().y / low
	var h: float = load("res://scripts/bodies.gd").height_for(role)
	var top: float = _crouch.tall * unit if _crouch.tall > 0.0 else h * LOOK_TALLER
	var up := clampf(_vel.y, 0.0, 10.0)
	var rise := up * DUCK_RISE   # (a jump goes on until the body itself is stopped)
	var lid := _lid(feet, h, h * LOOK_TALLER + rise + 0.3, body)
	var goal := minf(maxf(lid.x - rise, h * CROUCHED) - DUCK_GAP, top)
	_wing_room = maxf(_wing_lid - rise, h * CROUCHED) - DUCK_GAP
	if _room == INF and goal < top:
		_room = top * low   # (from as tall as it is drawn: it may have stood there)
		_room_v = 0.0
	if _room < INF:
		var most := clampf((_room - goal) / maxf(lid.y - 0.05, 0.04), DUCK_SPEED + up, 9.0 + up) if goal < _room else DUCK_SPEED
		var go := clampf((goal - _room) * 22.0, -most, most)
		# (it brakes as hard as it takes: it went 40 cm too far down where it had to be quick, and was squashed for that)
		_room_v = go if go * _room_v > 0.0 and absf(go) < absf(_room_v) else move_toward(_room_v, go, most * 14.0 * delta)
		if goal < _room:
			_room_v = minf(_room_v, maxf(-up, (goal - _room) / delta))   # (the feet come up: the head can stay where it is)
			_room = maxf(_room + _room_v * delta, goal)
		else:
			_room = minf(_room + _room_v * delta, top)
	# all the way down and still too tall: the rest is drawn shorter. Standing up under a low ceiling: as standing there
	var to := 1.0
	if crouching:
		if _room < INF and _crouch.least > 0.0:
			to = clampf(_room / (_crouch.least * unit), LOW_LEAST, 1.0)
	elif _above < INF:
		to = clampf((_above - up * 0.05) / (h * LOOK_TALLER), LOW_LEAST, 1.0)
	_squash(look, move_toward(low, to, delta * 3.0))
	if _room >= top - 0.004 and goal >= top - 0.004:
		_room = INF
	if not crouching and _crouch.amount <= 0.0 and is_equal_approx(low, to) and _crouch.duck <= 0.0:
		_room = INF   # (up: from here on as standing)
		_crouch.room = INF
		return
	_crouch.room = minf(_room, 90.0) / low / unit


# What is over the head and over the way it goes: how high over the feet the lowest of it is (INF: nothing up to `most`),
# and in how many seconds it is there. Looked for from the top of the crouched body up: whatever starts lower can't be gone
# under, and a look up from inside a wall or a crate finds nothing. Standing up again what is ahead no longer counts, and what
# is about the head and over the wings only while it goes on: whoever stands beside an opening stands as anywhere.
func _lid(feet: Vector3, h: float, most: float, body: CollisionObject3D) -> Vector2:
	var space := get_world_3d().direct_space_state
	var ahead := _sk.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var side := ahead.cross(Vector3.UP)
	var pace := _going.length()
	var way := Vector3(_going.x, 0.0, _going.y) / pace if pace > 0.3 else ahead
	var s := h / 1.7
	var from := h * CROUCHED - 0.05 * s
	var head := ahead * maxf(_crouch.front, 0.0) * _sk.global_basis.get_scale().z
	var spread: bool = _wm != null and not _wm._demon()   # (a demon's are shut down its back)
	var lead := (0.17 + (WINGS_LEAD if spread else 0.0)) * s
	var far := clampf(pace * DUCK_SOON, DUCK_FAR.x, DUCK_FAR.y) + lead
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1 | NET_LAYER, [body.get_rid()])
	q.hit_back_faces = false
	# (as far as there is no wall in the way)
	q.from = feet + Vector3.UP * from
	q.to = q.from + head + way * far
	var wall := space.intersect_ray(q)
	if not wall.is_empty():
		far = maxf(((wall["position"] as Vector3) - q.from - head).dot(way), 0.0)
	# the back, the middle, round the head; then along the way
	var at := [Vector3.ZERO, ahead * -0.2 * s, head, head + ahead * 0.17 * s, head - way * 0.17 * s, head + side * 0.14 * s, head - side * 0.14 * s]
	var here := at.size()
	var n := ceili(far / DUCK_STEP)
	for i in n:
		at.append(head + way * far * (i + 1.0) / n)
	var out := Vector2(INF, 0.0)
	var on := crouching or pace > 0.3
	_above = INF
	for i in (at.size() if crouching else here if on else 1):
		q.from = feet + (at[i] as Vector3) + Vector3.UP * from
		q.to = feet + (at[i] as Vector3) + Vector3.UP * most
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit["collider"] is CharacterBody3D or hit["collider"] is AnimatableBody3D or (hit["collider"] as Node).is_in_group("prop"):
			continue
		var y: float = hit["position"].y - feet.y
		if i == 0:
			_above = y
		if y < out.x - 0.01:
			out = Vector2(y, 0.0 if i < here else maxf(far * (i - here + 1.0) / n - lead, 0.0) / maxf(pace, 0.5))
	if _wm == null:
		return out
	var lid := INF
	var near := INF
	for w: Vector2 in WINGS_AT:
		for soon: float in [0.0, far]:
			q.from = feet + (side * w.y - ahead * w.x) * s + way * soon + Vector3.UP * from
			q.to = q.from + Vector3.UP * (most - from)
			var hit := space.intersect_ray(q)
			if not (hit.is_empty() or hit["collider"] is CharacterBody3D or hit["collider"] is AnimatableBody3D or (hit["collider"] as Node).is_in_group("prop")):
				# (not what is behind a wall)
				q.to = q.from
				q.from = feet + Vector3.UP * from
				if not space.intersect_ray(q).is_empty():
					continue
				lid = minf(lid, hit["position"].y - feet.y)
				if soon == 0.0 and spread and w.x < WINGS_HOLD:
					near = minf(near, hit["position"].y - feet.y)
	if on and near < out.x - 0.01:
		out = Vector2(near, out.y if out.x < INF else 0.15)
	lid = minf(lid, out.x)
	if lid < INF or feet.distance_to(_wing_seen) > WINGS_STAY * s:
		_wing_lid = lid
		_wing_seen = feet
	return out


# Which way the legs should run (see BACK_IN): the travel direction against the way the skeleton faces, the hips eased
# toward it, and the gait's direction.
func _steer(delta: float, gaiting: bool) -> void:
	var want := 0.0
	var flat := Vector3(_vel.x, 0.0, _vel.z)
	if gaiting and _sk != null and flat.length() > 0.3:
		var d := _sk.global_basis.inverse() * flat
		var ang := atan2(d.x, d.z)   # (the skeleton faces +Z; + is toward her left)
		if _back and absf(ang) < BACK_OUT:
			_back = false
		elif not _back and absf(ang) > BACK_IN:
			_back = true
		want = wrapf(ang - PI, -PI, PI) if _back else ang
	elif not gaiting:
		_back = false
	# (always between about -110 and 110 degrees, so easing never swings the hips round through the back)
	_yaw = lerpf(_yaw, want, 1.0 - exp(-TURN_EASE * delta))
	if _turn:
		_turn.yaw = _yaw
	if gaiting and anim != null:
		anim.speed_scale = -_rate if _back else _rate


# ---------------- legs ----------------

# Walk or run, and how fast, from the speed over the ground.
const RUNS_ON := 0.4      # s somebody who runs is shown running at a speed that wouldn't have set them off (a first guess)
var _slower := 0.0        # ...and for how long that has been so

func _pace(delta: float) -> void:
	var to_m := _sk.global_basis.get_scale().y if _sk else 0.0
	var crouched: float = _crouch.amount if _crouch else 0.0
	var walk := _stride("Walking_A", crouched) * to_m   # m/s the feet carry the body at rate 1
	var run := _stride("Running_A", 0.0) * to_m
	if walk <= 0.0 or run <= 0.0:
		_play("Running_A" if _speed > 4.8 else "Walking_A")   # (a body we can't measure: as it always was)
		_rate = 1.0
		anim.speed_scale = 1.0
		return
	var fast := _cadence(to_m)
	var gait := "Walking_A"
	var sneak := _stride("Sneaking", crouched) * to_m if crouching else 0.0
	var sprint := _stride("Sprinting", 0.0) * to_m   # (0: this body has no sprint)
	var running: bool = _playing in ["Running_A", "Sprinting"]
	if not crouching:
		# whichever is nearer its natural pace (the geometric middle of the two), with a little hysteresis
		# (but not for ever: one late picture made a run of a 2 m/s walk, and it stayed one till they slowed down; Dec 26)
		var cut := sqrt(walk * run)
		_slower = _slower + delta if running and _speed <= cut * 1.1 else 0.0
		gait = "Running_A" if _speed > cut * (0.9 if running and _slower < RUNS_ON else 1.1) else "Walking_A"
	elif _speed > run * RUN_RATES.y * fast * 0.8:
		gait = "Running_A"   # (crouched but going far too fast for any walk: a dash's momentum, a speed rule)
	elif sneak > 0.0:
		gait = "Sneaking"
	if gait == "Running_A" and sprint > 0.0 and _speed > run * SPRINT_RATE * fast * (0.9 if _playing == "Sprinting" else 1.0):
		gait = "Sprinting"
	var want: float
	if gait == "Sprinting":
		want = clampf(_speed / sprint, RUN_RATES.x, RUN_RATES.y * fast)
	elif gait == "Running_A":
		want = clampf(_speed / run, RUN_RATES.x, RUN_RATES.y * fast)
	elif gait == "Sneaking":
		want = clampf(_speed / sneak, SNEAK_RATES.x, SNEAK_RATES.y * fast)
	else:
		want = clampf(_speed / walk, WALK_RATES.x, (SNEAK_RATES.y if crouching else WALK_RATES.y) * fast)
	if gait != _playing:
		_rate = want
	_play(gait)
	_rate = lerpf(_rate, want, minf(1.0, delta * RATE_EASE))
	anim.speed_scale = _rate


# A small body's legs swing faster (pendulums: cadence goes as one over the square root of leg length), so its top
# rate is higher: a demon at 60% scrambles, a tall angel strides.
func _cadence(to_m: float) -> float:
	if _sk == null:
		return 1.0
	if _hip_rest < 0.0:
		var hips := _sk.find_bone("hips")
		_hip_rest = _sk.get_bone_global_rest(hips).origin.y if hips >= 0 else 1.0
	return clampf(sqrt(0.9 / maxf(_hip_rest * to_m, 0.05)), 1.0, 1.35)


# How fast a planted foot moves back at rate 1 (skeleton units a second), blended for a part crouch.
func _stride(anim_name: String, crouched: float) -> float:
	var up := _measure(anim_name, false)
	if crouched <= 0.001:
		return up
	return lerpf(up, _measure(anim_name, true), crouched)


# Worked out from the animation's own keys (no need to play it): the leg bones posed through one cycle, with what a
# gown does to them (a shortened swing; the crouch leaves the feet where the animation has them). The mid-foot (between
# ankle and ball) counts as planted while it is the lower foot and near its lowest (crouched, the lower one always stands:
# crouch_modifier.gd); its mean speed backward then is the answer.
# (asked for several times a frame. All that decides it is fixed once setup() has run, so each body keeps its answers)
func _measure(anim_name: String, crouched: bool) -> float:
	if _sk == null or anim == null or not anim.has_animation(anim_name):
		return 0.0
	var a := anim.get_animation(anim_name)
	var mine: Dictionary = _own[int(crouched)]
	var had = mine.get(anim_name)
	if had != null and had[0] == a:
		return had[1]
	var gown := {}
	for m in _sk.get_children():
		if m is SkeletonModifier3D and m.get("keep") is Dictionary:
			gown = {"keep": m.get("keep"), "crouched": m.get("crouched")}
	var key := "%d|%s|%s|%s|%s" % [a.get_instance_id(), anim_name, str(_sk.get_bone_rest(_sk.find_bone("foot.l")).origin), str(gown), crouched]
	if _strides.has(key):
		mine[anim_name] = [a, _strides[key]]
		return _strides[key]
	var pos_t := {}
	var rot_t := {}
	for t in a.get_track_count():
		var bone := str(a.track_get_path(t)).get_slice(":", 1)
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			pos_t[bone] = t
		elif a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot_t[bone] = t
	var ends := []
	for s in ["l", "r"]:
		ends.append([_sk.find_bone("foot." + s), _sk.find_bone("toes." + s)])
	if ends[0][0] < 0 or ends[0][1] < 0 or ends[1][0] < 0 or ends[1][1] < 0:
		_strides[key] = 0.0
		mine[anim_name] = [a, 0.0]
		return 0.0
	var c := 0.0
	if not gown.is_empty() and crouched:
		c = 1.0
	var n := stride_samples
	var length := a.length
	# (a gait that rolls off the ball of the foot, scripts/run_gait.gd, is measured at the ball: the mid-foot rises and
	# swings forward over it as the heel lifts, and pacing by that dragged the planted ball back)
	var at_ball := a.has_meta("ball_contact")
	var feet := []   # per sample: [left mid-foot, right mid-foot]
	for i in n + 1:
		var time := length * i / n
		var memo := {}
		var pair := []
		for e in ends:
			var ball := _bone_at(a, e[1], time, pos_t, rot_t, gown, c, memo).origin
			pair.append(ball if at_ball else (_bone_at(a, e[0], time, pos_t, rot_t, gown, c, memo).origin + ball) * 0.5)
		feet.append(pair)
	var low := INF
	for p in feet:
		low = minf(low, minf(p[0].y, p[1].y))
	var sum := 0.0
	var count := 0
	var dt := length / n
	var down := FOOT_DOWN * (0.3 if at_ball else 1.0)   # (the ball only rises as the foot lands toes-up: not planted yet)
	for i in range(1, feet.size()):
		for k in 2:
			var p0: Vector3 = feet[i - 1][k]
			var p1: Vector3 = feet[i][k]
			if p1.y <= feet[i][1 - k].y and (crouched or (p1.y < low + down and p0.y < low + down)):
				sum += (p0.z - p1.z) / dt   # (KayKit faces +Z: a planted foot moves to -Z)
				count += 1
	var speed := sum / count if count > 0 else 0.0
	_strides[key] = maxf(speed, 0.0)
	mine[anim_name] = [a, _strides[key]]
	return _strides[key]


# A bone's pose in skeleton space at `time` (the animation's keys, else the rest), with the gown's changes.
func _bone_at(a: Animation, b: int, time: float, pos_t: Dictionary, rot_t: Dictionary, gown: Dictionary, c: float, memo: Dictionary) -> Transform3D:
	if memo.has(b):
		return memo[b]
	var name := _sk.get_bone_name(b)
	var rest := _sk.get_bone_rest(b)
	var p: Vector3 = a.position_track_interpolate(pos_t[name], time) if pos_t.has(name) else rest.origin
	var q: Quaternion = a.rotation_track_interpolate(rot_t[name], time) if rot_t.has(name) else rest.basis.get_rotation_quaternion()
	if not gown.is_empty() and (gown["keep"] as Dictionary).has(name):
		var k: float = lerpf(gown["keep"][name], (gown["crouched"] as Dictionary).get(name, gown["keep"][name]), c)
		q = rest.basis.get_rotation_quaternion().slerp(q, k)
	var local := Transform3D(Basis(q), p)
	var parent := _sk.get_bone_parent(b)
	var out := local if parent < 0 else _bone_at(a, parent, time, pos_t, rot_t, gown, c, memo) * local
	memo[b] = out
	return out

