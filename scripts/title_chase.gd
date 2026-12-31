# The title screen's chase (Ted, Dec 11: "Would it be possible to have the Angel chase the demon, every now and then, on
# the main menu screen?"). Reworked Dec 13 to Ted's note: "not terribly smooth and it ends with them abruptly
# disappearing... Near the end, the demon falls on the ground? Or was hit? I can't tell and there is a weird skip...
# please add the demon throwing a little hellfire back at the angel, maybe flying a little before he gets pelted and
# knocked to the ground. He hops back off and the angel chases him away and they fade away into the church or demon hut".
#
# The little story, about 16 s, every 45-90 s while the main menu panel is up:
#   1. The demon bolts out of the chapel's door (fading in from inside), the angel a beat behind him.
#   2. Between the two standing in front he pulls up, turns and throws a small Hellfire back at her (the game's own
#      Hellfire, fire.gd, made small, silent and without its flickering light); she flinches as it lands in front of her.
#   3. He springs into the air and flies off (the game's own demon flight: wings beating, Effects.fly_flames under him),
#      turns round in the air to gloat...
#   4. ...and she pelts him with her blessing (projectile.gd's own look). Knocked backwards out of the air in a clear
#      arc, he lands flat on his back in a puff of dust.
#   5. He sits up, gets to his feet, and runs for the Demon Den with the angel after him; both fade out as they go in
#      through its door.
# Everything is laid out on a clock: each body's ground track is a smooth curve through timed keys (cubic Hermite,
# zero speed at every stop), so nothing jumps; the one-off moves (throw, flinch, fall, sit up, stand) are cross-faded
# into each other, and where a move ends with the hips somewhere else (the fall leaves them a metre behind the feet,
# sitting up brings them forward) the body's origin slides by exactly that while the poses blend, then eases back while
# he runs. The fades go by where a body is (into the chapel's / Den's doorway), not by time.
# Two real bodies in stock looks (a matching set per team, not the ones the player wears: those stand in front), made
# ONCE through Bodies.make and reused. Their shaders and the effects' are drawn once out of sight inside the chapel
# when the bodies are first ready (the first use of a shader stalls a frame: that was part of the old "skip").
# Nothing here touches gameplay, sound or the network. Anything else opening over the menu calls a run off.
extends Node3D

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Projectile = preload("res://scripts/projectile.gd")
const Blessings = preload("res://scripts/blessings.gd")
const Effects = preload("res://scripts/effects.gd")
const Fire = preload("res://scripts/fire.gd")
const Skills = preload("res://scripts/skills.gd")
const Stage = preload("res://scripts/title_stage.gd")
const OpenWings = preload("res://scripts/open_wings.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")

const EVERY := Vector2(45.0, 90.0)   # seconds from one run's start to the next
const FIRST_AT := 14.0               # the first, after the menu shows
const TURN_RATE := 7.0               # how quickly a body turns to face where it wants (per second)
const RELEASE := 0.68                # "Throw": the moment the hand lets go (its fastest swing)

# --- the clock (seconds into a run) ---
const D_THROW := 4.45                # the demon's throw starts (he has stopped at T1 by 4.25)
const FIRE_FLIGHT := 0.55
const D_JUMP := 5.75                 # Jump_Start: crouch, then spring at +0.3
const D_LIFT := 6.05                 # ...when his feet leave the ground
const D_TURN := 7.45                 # turns round in the air to face her
const D_GLOAT := 7.85
const HIT := 8.75                    # her blessing hits him
const BLESS_FLIGHT := 0.5
const LAND := 9.35                   # flat on his back
const SIT := 10.4                    # sits up (a 0.5 s cross-fade)
const SIT_BLEND := 0.5
const STAND := 11.0                  # gets up (Sit_Floor_StandUp, 1.13 s)
const RUN_OFF := 12.1
const A_FLINCH := 5.62
const A_THROW := HIT - BLESS_FLIGHT - RELEASE
const A_CHEER := 9.0
const A_CHEER_END := 10.7
# What she does over him once he is down: she spreads her wings, as the angel standing in front does (open_wings.gd),
# quicker, so she is still at the Den in time. false: the arms-up "Cheer" she did until Dec 24.
static var spread_wings := true
const WINGS_RATE := 2.35

var main: Node
var angel: Node3D
var demon: Node3D
var kind := "holy_light"             # the angel's blessing (its outfit's own, else Holy Light)
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _next := FIRST_AT
var _running := false
var _pt := 0.0                       # time into this run
var _keys_d: Array = []              # [time, Vector3 (x, height above the ground, z), velocity or null]
var _keys_a: Array = []
var _cues: Array = []                # [time, Callable], in order
var _off_d: Array = []               # [time, Vector3, eased]: the demon's origin slid (see the header)
var _shots: Array = []               # [projectile, from, to, age, flight, arc]
var _flames: CPUParticles3D          # the demon's flight fire (Effects.fly_flames), on a holder at his feet
var _flame_holder: Node3D
var _geo := {}                       # body -> its GeometryInstance3Ds (for the fades)
var _alpha := {}                     # body -> the alpha last set
var _warm := 0                       # 0 not yet, 1..n warming up out of sight, -1 done
var _fire_at := Vector3.ZERO
var _cheer_end := A_CHEER + OpenWings.LENGTH / WINGS_RATE if spread_wings else A_CHEER_END


func _init(m: Node = null) -> void:
	main = m


func _ready() -> void:
	# (a seed of the day: the same pair all day, another pair tomorrow)
	_rng.seed = int(Time.get_unix_time_from_system() / 86400.0) * 7919 + 17
	var worn: Dictionary = main.outfits if main != null and "outfits" in main else {}
	var oa := _pick("angel", worn)
	var od := _pick("demon", worn)
	var t := str(oa.get("trail", ""))
	kind = t if t in Blessings.names() else "holy_light"
	angel = Bodies.make("angel", oa)
	demon = Bodies.make("demon", od)
	for b in [angel, demon]:
		add_child(b)
		_rest(b)
	_flame_holder = Node3D.new()
	add_child(_flame_holder)
	_flames = Effects.fly_flames()
	_flame_holder.add_child(_flames)
	Effects.flame_body(_flames, func() -> Array: return [demon, ""])
	Effects.tint_flames(_flames, Characters.trail_color("demon", od))
	_build_tracks()


# A stock look for the team: one of the Wardrobe's matching sets, not the one the player wears (else Amari / Krampus).
func _pick(role: String, worn: Dictionary) -> Dictionary:
	var own := str((worn.get(role, {}) as Dictionary).get("head", ""))
	var sets: Array = Characters.matching_sets(role).filter(func(e): return str(e[1].get("head", "")) != own)
	if sets.is_empty():
		return Characters.default_outfit(role)
	return (sets[_rng.randi_range(0, sets.size() - 1)][1] as Dictionary).duplicate()


# ---------------------------------------------------------------- the tracks

func _v(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, up, z)


func _build_tracks() -> void:
	var c_in := Stage.from_chapel(0.0, 3.6)       # in the nave, out of the light
	var c_out := Stage.from_chapel(0.0, 8.0)      # just past the doorstep
	var d_out := Stage.from_den(0.0, 8.0)
	var d_door := Stage.from_den(0.0, 5.0)
	var d_in := Stage.from_den(0.0, 2.5)
	var d_deep := Stage.from_den(0.0, 2.0)
	# (The open ground between the two standing in front, below the logo and left of the menu, is the stage: at 16:9 the
	# menu covers the Den, so everything that must be seen happens in that gap, deeper in for the fall.)
	var t1 := _v(0.5, -1.6)                       # where he turns to throw
	var hover := _v(0.9, -3.5, 0.75)              # where he gloats, up under the logo (0.75 m up: Dec 16, the logo moved
	# right of the angel and sits over this spot on wide screens, so he hovers lower to stay clear of its letters; was 1.05)
	var land := _v(0.9, -5.3)                     # where he lands, knocked away from her
	var lie := land + _v(0.0, -0.11)
	var ZERO := Vector3.ZERO
	_keys_d = [
		[0.0, _v(c_in.x, c_in.z), ZERO],
		[1.3, _v(c_out.x, c_out.z), null],
		[2.5, _v(-5.9, -3.6), null],
		[3.55, _v(-2.4, -1.75), null],
		[4.25, t1, ZERO],
		[D_LIFT, t1, ZERO],
		[6.7, _v(0.75, -2.55, 0.5), null],
		[7.4, hover, ZERO],
		[HIT, hover, ZERO, Vector3(0.1, 1.2, -2.6)],                     # pelted: thrown back and up...
		[LAND, land, Vector3(0.1, -5.5, -1.0), Vector3(0.05, 0.0, -0.5)],  # ...and down flat
		[LAND + 0.22, lie, ZERO],
		[RUN_OFF, lie, ZERO],
		[13.0, _v(3.0, -6.0), null],
		[13.7, _v(6.2, -6.3), null],
		[14.3, _v(d_out.x, d_out.z), null],
		[14.9, _v(d_door.x, d_door.z), null],
		[15.5, _v(d_in.x, d_in.z), null],
		[16.0, _v(d_deep.x, d_deep.z), ZERO],
	]
	var a_stop := _v(-2.3, -1.3)                  # she pulls up as the fire lands in front of her
	var a_throw := _v(-1.6, -0.1)              # (well left of him: never in front of him on screen)
	_fire_at = Vector3(-1.5, 0.0, -1.3)
	_keys_a = [
		[0.8, _v(c_in.x, c_in.z), ZERO],
		[2.1, _v(c_out.x, c_out.z), null],
		[3.3, _v(-6.2, -3.7), null],
		[4.4, _v(-3.4, -2.0), null],
		[5.25, _v(-2.65, -1.5), null],
		[5.7, a_stop, ZERO],
		[6.1, a_stop, ZERO],
		[6.75, _v(-2.1, -0.25), null],               # round the fire on the near side
		[7.35, a_throw, ZERO],
		[_cheer_end, a_throw, ZERO],
		[11.9, _v(0.0, -3.6), ZERO],                # up to him as he gets up...
		[12.15, _v(0.0, -3.6), ZERO],
		[12.8, _v(2.2, -5.3), null],                # ...and after him
		[13.6, _v(5.6, -6.2), null],
		[14.3, _v(8.4, -6.3), null],
		[14.85, _v(d_out.x, d_out.z), null],
		[15.45, _v(d_door.x, d_door.z), null],
		[16.05, _v(d_in.x, d_in.z), null],
		[16.5, _v(d_deep.x, d_deep.z), ZERO],
	]


# Where on its track a body is at time t (x, height above the ground, z), and how fast it is going.
static func _track(keys: Array, t: float) -> Array:
	if t <= keys[0][0]:
		return [keys[0][1], Vector3.ZERO]
	var n := keys.size()
	if t >= keys[n - 1][0]:
		return [keys[n - 1][1], Vector3.ZERO]
	var i := 0
	while i < n - 2 and t >= keys[i + 1][0]:
		i += 1
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var dt := t1 - t0
	var p0: Vector3 = keys[i][1]
	var p1: Vector3 = keys[i + 1][1]
	var m0 := _tangent(keys, i, true) * dt
	var m1 := _tangent(keys, i + 1, false) * dt
	var s := (t - t0) / dt
	var s2 := s * s
	var s3 := s2 * s
	var p := (2.0 * s3 - 3.0 * s2 + 1.0) * p0 + (s3 - 2.0 * s2 + s) * m0 + (-2.0 * s3 + 3.0 * s2) * p1 + (s3 - s2) * m1
	var dp := ((6.0 * s2 - 6.0 * s) * p0 + (3.0 * s2 - 4.0 * s + 1.0) * m0 + (-6.0 * s2 + 6.0 * s) * p1 + (3.0 * s2 - 2.0 * s) * m1) / dt
	return [p, dp]


# (a key's velocity: given, or worked out from its neighbours; a 4th entry is the velocity leaving it, where something
# changes it at once: the blessing's hit, hitting the ground)
static func _tangent(keys: Array, i: int, leaving: bool) -> Vector3:
	if leaving and keys[i].size() > 3:
		return keys[i][3]
	if keys[i][2] != null:
		return keys[i][2]
	if i == 0 or i == keys.size() - 1:
		return Vector3.ZERO
	return ((keys[i + 1][1] as Vector3) - (keys[i - 1][1] as Vector3)) / (float(keys[i + 1][0]) - float(keys[i - 1][0]))


# The demon's origin slid at time t (piecewise: linear where it must match a cross-fade, eased where it hides in a run).
func _slide(t: float) -> Vector3:
	if _off_d.is_empty() or t <= _off_d[0][0]:
		return Vector3.ZERO
	for i in range(1, _off_d.size()):
		if t < _off_d[i][0]:
			var f: float = (t - _off_d[i - 1][0]) / maxf(_off_d[i][0] - _off_d[i - 1][0], 0.001)
			if _off_d[i][2]:
				f = smoothstep(0.0, 1.0, f)
			return (_off_d[i - 1][1] as Vector3).lerp(_off_d[i][1], f)
	return _off_d[_off_d.size() - 1][1]


func _place(b: Node3D, keys: Array, t: float) -> Vector3:
	var tr := _track(keys, t)
	var p: Vector3 = tr[0]
	var up := maxf(p.y, 0.0)
	if b == demon:
		up += 0.05 * sin((t - 7.95) * TAU * 0.7) * smoothstep(7.7, 8.0, t) * (1.0 - smoothstep(8.6, HIT, t))   # (hovering)
		p += _slide(t)
	var at := Vector3(p.x, 0.0, p.z)
	at.y = Stage.ground_y(at) + up
	b.position = at
	return tr[1]


# ---------------------------------------------------------------- running it

func _rest(b: Node3D) -> void:
	b.visible = false
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.position = Vector3(30, 0, -10)


static func _built(b: Node) -> bool:
	return is_instance_valid(b) and (not ("pending" in b) or str(b.get("pending")) == "")


func _menu_up() -> bool:
	return main == null or main.menus == null or main.menus.shows("main")


func _process(delta: float) -> void:
	_t += delta
	if _warm >= 0 and _built(angel) and _built(demon):
		if _unseen:
			pass
		elif _warm == 0 and DisplayServer.get_name() != "headless" and not FirstDraw.known("title chase"):
			_warm_slowly()
		elif not _slow:
			_warm_up()
		return
	if spread_wings and _built(angel):
		OpenWings.prepare(angel)
	if not _menu_up():
		if _running:
			_stop()
		_next = maxf(_next, _t + _rng.randf_range(10.0, 20.0))
		return
	if not _running:
		if _t >= _next:
			if _built(angel) and _built(demon):
				_start()
			else:
				_next = _t + 5.0
		return
	_pt += delta
	while not _cues.is_empty() and _pt >= _cues[0][0]:
		var c: Callable = _cues.pop_front()[1]
		c.call()
	var vd := _place(demon, _keys_d, _pt)
	var va := _place(angel, _keys_a, _pt)
	_face(demon, _want_d(vd), delta)
	_face(angel, _want_a(va), delta)
	_flame_holder.position = demon.position + Vector3.UP * 0.08
	_fade_by_place(demon)
	_fade_by_place(angel)
	_fly_shots(delta)
	if _pt > 16.7:
		_stop()
		_next = _t + _rng.randf_range(EVERY.x, EVERY.y) - 16.7   # (counted from this run's start)


func _start() -> void:
	_running = true
	_pt = 0.0
	_off_d.clear()
	for b in [angel, demon]:
		b.process_mode = Node.PROCESS_MODE_INHERIT
		_geo[b] = b.find_children("*", "GeometryInstance3D", true, false)
		_alpha[b] = -1.0
		_set_alpha(b, 0.0)
	_place(demon, _keys_d, 0.0)
	_place(angel, _keys_a, 0.0)
	_face(demon, Stage.from_chapel(0.0, 9.0) - Stage.from_chapel(0.0, 3.0), 1.0, true)
	_face(angel, Stage.from_chapel(0.0, 9.0) - Stage.from_chapel(0.0, 3.0), 1.0, true)
	demon.set("flying", false)
	_cues = [
		[D_THROW, func(): _move(demon, "Throw", 1.25, 0.15)],
		[D_THROW + RELEASE, _hellfire],
		[A_FLINCH, func(): _move(angel, "Hit_A", 0.62, 0.12)],
		[D_JUMP, func(): _move(demon, "Jump_Start", 0.42, 0.12)],
		[D_LIFT, func():
			demon.set("flying", true)
			_flames.emitting = true],
		[A_THROW, func(): _move(angel, "Throw", 1.25, 0.15)],
		[D_GLOAT, func(): _move(demon, "Cheer", 0.95, 0.25)],
		[A_THROW + RELEASE, _bless],
		[HIT, _pelted],
		[A_CHEER, func():
			if not (spread_wings and OpenWings.play(angel, WINGS_RATE)):
				_move(angel, "Cheer", 1.62, 0.2)],
		[LAND, func():   # (a puff of dust under his back, where Death_A has laid him)
			var sk := _skeleton(demon)
			Effects.dust(self, demon.position + (sk.global_basis * Vector3(0, 0, -0.75) if sk else Vector3.ZERO), 0.7, 12)],
		[SIT, _sit_up],
		[STAND, func(): _move(demon, "Sit_Floor_StandUp", 1.13, 0.12)],
	]


func _stop() -> void:
	_running = false
	_cues.clear()
	for s in _shots:
		if is_instance_valid(s[0]):
			s[0].queue_free()
	_shots.clear()
	if _flames:
		_flames.emitting = false
	if is_instance_valid(demon):
		demon.set("flying", false)
	for b in [angel, demon]:
		if is_instance_valid(b):
			_set_alpha(b, 1.0)
			_rest(b)


# A one-off move, cross-faded in over `blend` (the rig's own play_action always blends 0.08 s: too sudden for these)
# and held for `hold` seconds before the rig goes back to its own walk / run / idle / flight.
func _move(b: Node3D, anim: String, hold: float, blend: float) -> void:
	var ap: AnimationPlayer = b.get("anim") if is_instance_valid(b) else null
	if ap == null or not ap.has_animation(anim):
		return
	b.set("_playing", anim)
	ap.speed_scale = 1.0
	ap.play(anim, blend)
	b.set("_action_until", Time.get_ticks_msec() / 1000.0 + hold)


# The demon's throw: a small Hellfire, lobbed back to land just in front of the angel.
func _hellfire() -> void:
	var fwd := -demon.global_basis.z.normalized()
	var from := demon.position + Vector3.UP * 0.85 + fwd * 0.25
	var to := Vector3(_fire_at.x, Stage.ground_y(_fire_at), _fire_at.z)
	var f := Fire.new()
	f.from = from
	f.to = to
	f.flight_time = FIRE_FLIGHT
	f.vel = (to - from) / FIRE_FLIGHT + Vector3.UP * 0.5 * Skills.FIRE_GRAVITY * FIRE_FLIGHT
	f.radius = 0.45
	f.life_time = 1.7
	add_child(f)
	_quiet(f)


# Fire.gd as it is in a game, minus what doesn't belong on the title: its sounds and its light (which flickers several
# times a second; nothing on the title may).
static func _quiet(f: Node) -> void:
	for p in f.find_children("*", "AudioStreamPlayer3D", true, false):
		(p as AudioStreamPlayer3D).max_db = -80.0
	for l in f.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false


# Her blessing, thrown to hit him in the chest where he hovers at HIT.
func _bless() -> void:
	var fwd := -angel.global_basis.z.normalized()
	var from := angel.position + Vector3.UP * 1.45 + fwd * 0.35 + Vector3(fwd.z, 0, -fwd.x) * 0.25
	var hp: Vector3 = _track(_keys_d, HIT)[0]
	var to := Vector3(hp.x, Stage.ground_y(Vector3(hp.x, 0, hp.z)) + hp.y + 0.6 * _dscale(), hp.z)
	var p := Projectile.new()
	p.kind = kind
	p.color = Blessings.color(kind)
	p.visual_only = true
	p.showcase = true
	p.damage = 0
	p.position = from
	p.velocity = (to - from) / BLESS_FLIGHT
	add_child(p)
	_shots.append([p, from, to, 0.0, BLESS_FLIGHT, 0.35])


func _dscale() -> float:
	return 1.0 if not is_instance_valid(demon) else maxf(0.5, demon.scale.x)


func _fly_shots(delta: float) -> void:
	var keep: Array = []
	for s in _shots:
		var p: Node3D = s[0]
		if not is_instance_valid(p):
			continue
		s[3] += delta
		var f: float = s[3] / s[4]
		if f >= 1.0:
			p.call("_impact_look", s[2], ((s[2] as Vector3) - (s[1] as Vector3)).normalized() * -1.0, true)
			p.call("_leave_trail")
			p.queue_free()
			continue
		p.position = (s[1] as Vector3).lerp(s[2], f) + Vector3.UP * float(s[5]) * sin(PI * f)
		p.velocity = ((s[2] as Vector3) - (s[1] as Vector3)) / float(s[4]) + Vector3.UP * float(s[5]) * PI * cos(PI * f) / float(s[4])
		keep.append(s)
	_shots = keep


# Hit: out of the air backwards, falling flat (Death_A lays him on his back as the arc brings him down).
func _pelted() -> void:
	demon.set("flying", false)
	_flames.emitting = false
	_move(demon, "Death_A", SIT - HIT + 0.3, 0.15)


# Lying on his back to sitting up: Death_A leaves his hips a metre behind his feet, sitting brings them forward over
# his seat, so while the two poses cross-fade the body slides back by just that much (the hips stay where they lie),
# then that is eased off again while he runs.
func _sit_up() -> void:
	var shift := _hips(demon, "Death_A_Pose") - _hips(demon, "Sit_Floor_Idle")
	var sk := _skeleton(demon)
	var w := (sk.global_basis * shift) if sk != null else Vector3.ZERO
	w.y = 0.0
	_off_d = [[SIT, Vector3.ZERO, false], [SIT + SIT_BLEND, w, false], [RUN_OFF + 0.1, w, false], [RUN_OFF + 1.3, Vector3.ZERO, true]]
	_move(demon, "Sit_Floor_Idle", STAND - SIT + 0.05, SIT_BLEND)   # (Idle, not the 0-length Pose: a pose ends at once and cuts the cross-fade short)


static func _skeleton(b: Node) -> Skeleton3D:
	var sks := b.find_children("*", "Skeleton3D", true, false)
	return sks[0] if not sks.is_empty() else null


# Where an animation's first frame puts the hips (skeleton space, in their parent bone's frame).
static func _hips(b: Node, anim: String) -> Vector3:
	var ap: AnimationPlayer = b.get("anim")
	if ap == null or not ap.has_animation(anim):
		return Vector3.ZERO
	var a := ap.get_animation(anim)
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_POSITION_3D and str(a.track_get_path(i)).ends_with(":hips"):
			var p: Vector3 = a.position_track_interpolate(i, 0.0)
			var sk := _skeleton(b)
			if sk != null:
				var parent := sk.get_bone_parent(sk.find_bone("hips"))
				if parent >= 0:
					p = sk.get_bone_rest(parent).basis * p
			return Vector3(p.x, 0.0, p.z)
	return Vector3.ZERO


# Which way each wants to face: along its path while it runs or flies; at the other one while throwing, flinching,
# gloating and lying there; and so on.
func _want_d(vel: Vector3) -> Vector3:
	if _pt >= D_THROW - 0.25 and _pt < D_JUMP:
		return angel.position - demon.position
	if _pt >= D_TURN and _pt < RUN_OFF:
		return angel.position - demon.position if _pt < HIT else Vector3.ZERO   # (from the hit on: as he lies)
	return vel


func _want_a(vel: Vector3) -> Vector3:
	if (_pt >= 5.1 and _pt < 6.2) or (_pt >= 7.1 and _pt < _cheer_end):
		return demon.position - angel.position
	return vel


# Bodies face -Z: turn this one toward `d` on the ground, smoothly (or at once). Too short a `d` keeps its heading.
func _face(b: Node3D, d: Vector3, delta: float, now := false) -> void:
	if Vector2(d.x, d.z).length() < 0.25:
		return
	var yaw := atan2(-d.x, -d.z)
	b.rotation.y = yaw if now else lerp_angle(b.rotation.y, yaw, 1.0 - exp(-TURN_RATE * delta))


# Fading in through the chapel's door, out through the Den's: by where the body is, so it can't pop.
func _fade_by_place(b: Node3D) -> void:
	var c := Stage.in_chapel(b.position)
	var d := Stage.in_den(b.position)
	var a := 1.0
	if absf(c.x) < 4.0 and c.z < 7.0:
		a = minf(a, smoothstep(3.8, 6.4, c.z))
	if absf(d.x) < 4.5 and d.z < 7.5:
		a = minf(a, smoothstep(3.6, 6.2, d.z))
	_set_alpha(b, a)


func _set_alpha(b: Node3D, a: float) -> void:
	a = clampf(a, 0.0, 1.0)
	if is_equal_approx(float(_alpha.get(b, -1.0)), a):
		return
	_alpha[b] = a
	b.visible = a > 0.004
	for g in _geo.get(b, []):
		if is_instance_valid(g):
			(g as GeometryInstance3D).transparency = 0.0 if a >= 0.999 else 1.0 - a


# The first time both bodies are ready: draw them, half see-through and then solid, and the effects the chase uses,
# for a few frames somewhere the camera can't see (behind the chapel's front wall, beside the door), so the shaders'
# first use (a stall of a frame or more) happens now and not halfway through a run.
func _warm_up() -> void:
	_warm += 1
	if _warm == 1:
		_warm_things(0.5)
	elif _warm == 6:
		for b in [angel, demon]:
			_set_alpha(b, 1.0)
	elif _warm >= 12:
		_warm_done()


# The first time this PC shows any of it, none of its pipelines are there: all at once they held the menu for 8 s (Dec 25). So all of
# it goes in unseen and burns out while the background makes them, and only then it is shown, a part a frame.
var _slow := false
var _unseen := false

func _warm_slowly() -> void:
	_warm = 1
	_slow = true
	RenderingServer.frame_pre_draw.connect(_keep_unseen)
	for alpha: float in [0.5, 1.0]:
		_unseen = true
		_warm_things(alpha)
		for b in [angel, demon]:
			for g: GeometryInstance3D in _geo[b]:
				FirstDraw.anew(g)
		await get_tree().create_timer(1.5).timeout
		await FirstDraw.settle(null, 20000, true)
		_unseen = false
		await FirstDraw.reveal([angel, demon, _flame_holder], null)
	RenderingServer.frame_pre_draw.disconnect(_keep_unseen)
	_slow = false
	if can_process() and _menu_up():
		FirstDraw.now_known("title chase")
	_warm_done()


# Last thing before each picture: the fire bursts and the dust rises a moment after they went in, and what they bring then was in the very next
# picture, which stood still till the driver had made it (3.3 s, twice, half a minute after a new player's first start: Dec 31).
func _keep_unseen() -> void:
	if _unseen:
		FirstDraw.hide(self)


func _warm_done() -> void:
	_warm = -1
	_flames.emitting = false
	for b in [angel, demon]:
		_rest(b)


func _warm_things(alpha: float) -> void:
	var spot := Stage.from_chapel(2.5, 3.3)
	spot.y = Stage.ground_y(spot)
	for b in [angel, demon]:
		_geo[b] = b.find_children("*", "GeometryInstance3D", true, false)
		_alpha[b] = -1.0
		b.process_mode = Node.PROCESS_MODE_INHERIT
		b.position = spot + Vector3(0.0, 0.0, 0.5 if b == angel else -0.4)
		_set_alpha(b, alpha)
	_flame_holder.position = spot
	_flames.emitting = true
	var f := Fire.new()
	f.from = spot + Vector3.UP
	f.to = spot
	f.flight_time = 0.06
	f.vel = (f.to - f.from) / 0.06 + Vector3.UP * 0.5 * Skills.FIRE_GRAVITY * 0.06
	f.radius = 0.3
	f.life_time = 0.6
	add_child(f)
	_quiet(f)
	var p := Projectile.new()
	p.kind = kind
	p.color = Blessings.color(kind)
	p.visual_only = true
	p.showcase = true
	p.damage = 0
	p.position = spot + Vector3.UP
	add_child(p)
	p.call("_impact_look", spot + Vector3.UP, Vector3.UP, true)
	p.queue_free()
	Effects.dust(self, spot, 0.5, 8)
