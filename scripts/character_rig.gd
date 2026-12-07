# Plays a character's animations from how it's moving (works the same for your own body, other
# players and bots: it just watches where it is each frame). Idle, walk, run, in the air, flying
# (wings spread), and one-off actions (throw, cheer, hit) on request.
extends Node3D

const LOOPING := ["Idle", "Walking_A", "Running_A", "Sprinting", "Jump_Idle", "Unarmed_Idle"]
const SneakGait = preload("res://scripts/sneak_gait.gd")
const TravelTurn = preload("res://scripts/travel_turn.gd")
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

var anim: AnimationPlayer
var wings: Node3D
var role := "angel"
var flying := false              # set by whoever owns it (demons flying)
var crouching := false           # sneaking: knees bent, low and leaning (crouch_modifier.gd)
var _crouch: Node
var tall := false                 # a tall body (scripts/tall_rig.gd): set before setup()
var tall_body: Script = null      # its script (scripts/tall/), which may bring its own crouch
var _sk: Skeleton3D
var _last := Vector3.ZERO
var _speed := 0.0
var _air := 0.0
var _playing := ""
var _action_until := 0.0
var _rate := 1.0                   # the walk / run's playback rate
var _turn: Node                    # travel_turn.gd: the hips toward the way the body travels
var _yaw := 0.0                    # its turn now (radians, skeleton space)
var _back := false                 # backpedalling
var _wm = null                     # the wings' motion (wing_motion.gd), if it has wings
# motion, as seen from here (smoothed: someone else's body moves in 20-a-second steps)
var _vel := Vector3.ZERO
var _vy_was := 0.0
var _ay := 0.0                     # vertical acceleration: about -13 to -20 in the air, about 0 on the ground
var _rising := false               # someone else's body on its way up from a launch


func setup(player: AnimationPlayer, wing_node: Node3D, team: String) -> void:
	anim = player
	wings = wing_node
	role = team
	for n in LOOPING:
		if anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	SneakGait.add(anim, tall)
	var sk = anim.get_parent().find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty():
		_sk = sk[0]
		_crouch = load("res://scripts/crouch_modifier.gd").new()
		if tall:
			load("res://scripts/tall_rig.gd").crouch(_crouch, tall_body)
		elif team == "demon":
			_crouch.head_scale = 1.25
		_sk.add_child(_crouch)
		_turn = TravelTurn.new()   # (after the crouch: it turns the pose the crouch has bent)
		_sk.add_child(_turn)
		# a mouth that opens and closes standing about (scripts/mouth_rig.gd), if the body registered one
		if _sk.has_meta("mouth") and not (_sk.get_meta("mouth") as Array).is_empty():
			add_child(load("res://scripts/mouth_rig.gd").new(_sk.get_meta("mouth"), get_instance_id()))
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
	_playing = name
	anim.speed_scale = 1.0
	anim.play(name, 0.08)
	_action_until = Time.get_ticks_msec() / 1000.0 + seconds


# A wing burst (0..1: about 0.45 a plain jump, 1 a dash or Holy Leap). The rig starts these itself from the motion;
# anything may call it too. A weaker one doesn't cut a stronger one short.
func burst(power: float) -> void:
	if _wm:
		_wm.burst(power)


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
	var flat := Vector2(move.x, move.z).length() / delta
	_speed = lerpf(_speed, flat, minf(1.0, delta * 10.0))
	var body := get_parent()
	while body != null and not body is CharacterBody3D:
		body = body.get_parent()
	var own := body is CharacterBody3D
	if own:
		_vel = (body as CharacterBody3D).velocity
	else:
		_vel = _vel.lerp(move / delta, minf(1.0, delta * 20.0))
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
	_air = 0.0 if grounded else _air + delta
	if _wm:
		_wm.update(delta, grounded, own, pos)
	if _crouch:
		_crouch.amount = move_toward(_crouch.amount, 1.0 if crouching and _air < 0.2 else 0.0, delta * 5.0)
	var gaiting := false
	if Time.get_ticks_msec() / 1000.0 >= _action_until:
		if flying or _air > 0.2:
			_play("Jump_Idle")
		elif _speed > 0.4:
			_pace(delta)
			gaiting = true
		else:
			_play("Idle")
	_steer(delta, gaiting)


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
		var cut := sqrt(walk * run)
		gait = "Running_A" if _speed > cut * (0.9 if running else 1.1) else "Walking_A"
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
	var hips := _sk.find_bone("hips")
	var leg := (_sk.get_bone_global_rest(hips).origin.y if hips >= 0 else 1.0) * to_m
	return clampf(sqrt(0.9 / maxf(leg, 0.05)), 1.0, 1.35)


# How fast a planted foot moves back at rate 1 (skeleton units a second), blended for a part crouch.
func _stride(anim_name: String, crouched: float) -> float:
	var up := _measure(anim_name, false)
	if crouched <= 0.001:
		return up
	return lerpf(up, _measure(anim_name, true), crouched)


# Worked out from the animation's own keys (no need to play it): the leg bones posed through one cycle, with what the
# skeleton's modifiers do to them (a gown's shortened swing, the crouch). The mid-foot (between ankle and ball)
# counts as planted while it is the lower foot and near its lowest; its mean speed backward then is the answer.
func _measure(anim_name: String, crouched: bool) -> float:
	if _sk == null or anim == null or not anim.has_animation(anim_name):
		return 0.0
	var a := anim.get_animation(anim_name)
	var gown := {}
	for m in _sk.get_children():
		if m is SkeletonModifier3D and m.get("keep") is Dictionary:
			gown = {"keep": m.get("keep"), "crouched": m.get("crouched")}
	var bends := {}
	var bend := 1.0
	var drop := 0.0
	if crouched and _crouch:
		bends = _crouch.bends
		bend = _crouch.bend
		drop = _crouch.hip_drop
	var key := "%d|%s|%s|%s|%s|%.3f|%.3f" % [a.get_instance_id(), anim_name, str(_sk.get_bone_rest(_sk.find_bone("foot.l")).origin),
		str(gown), str(bends), bend, drop]
	if _strides.has(key):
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
			var ball := _bone_at(a, e[1], time, pos_t, rot_t, gown, c, bends, bend, drop, memo).origin
			pair.append(ball if at_ball else (_bone_at(a, e[0], time, pos_t, rot_t, gown, c, bends, bend, drop, memo).origin + ball) * 0.5)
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
			if p1.y <= feet[i][1 - k].y and p1.y < low + down and p0.y < low + down:
				sum += (p0.z - p1.z) / dt   # (KayKit faces +Z: a planted foot moves to -Z)
				count += 1
	var speed := sum / count if count > 0 else 0.0
	_strides[key] = maxf(speed, 0.0)
	return _strides[key]


# A bone's pose in skeleton space at `time` (the animation's keys, else the rest), with the gown's and crouch's changes.
func _bone_at(a: Animation, b: int, time: float, pos_t: Dictionary, rot_t: Dictionary, gown: Dictionary, c: float,
		bends: Dictionary, bend: float, drop: float, memo: Dictionary) -> Transform3D:
	if memo.has(b):
		return memo[b]
	var name := _sk.get_bone_name(b)
	var rest := _sk.get_bone_rest(b)
	var p: Vector3 = a.position_track_interpolate(pos_t[name], time) if pos_t.has(name) else rest.origin
	var q: Quaternion = a.rotation_track_interpolate(rot_t[name], time) if rot_t.has(name) else rest.basis.get_rotation_quaternion()
	if not gown.is_empty() and (gown["keep"] as Dictionary).has(name):
		var k: float = lerpf(gown["keep"][name], (gown["crouched"] as Dictionary).get(name, gown["keep"][name]), c)
		q = rest.basis.get_rotation_quaternion().slerp(q, k)
	if bends.has(name):
		q = q * Quaternion(bends[name][0], deg_to_rad(bends[name][1] * bend))
	if name == "hips":
		p += Vector3.DOWN * drop
	var local := Transform3D(Basis(q), p)
	var parent := _sk.get_bone_parent(b)
	var out := local if parent < 0 else _bone_at(a, parent, time, pos_t, rot_t, gown, c, bends, bend, drop, memo) * local
	memo[b] = out
	return out

