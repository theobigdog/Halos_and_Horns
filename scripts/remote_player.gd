# Another player in an online match, as seen on this computer.
# Smoothly follows the positions the network sends, shows an angel, demon or
# possessed prop, and has collision so throws (on the host) can hit it.
#
# Anti-cheat: it only knows a player's name if that player is on YOUR team.
# A disguised demon seen by an angel is just an id, a position and a prop type.
extends AnimatableBody3D

const Characters = preload("res://scripts/characters.gd")
const Effects = preload("res://scripts/effects.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const CloudStep = preload("res://scripts/cloud_step.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Taunts = preload("res://scripts/taunts.gd")
const Aura = preload("res://scripts/aura.gd")
const Rides = preload("res://scripts/rides.gd")
const KnockHeard = preload("res://scripts/knock_heard.gd")
const Bounce = preload("res://scripts/bounce.gd")
const BallSeen = preload("res://scripts/ball_seen.gd")
const TeleportSpot = preload("res://scripts/teleport_spot.gd")
const ShoveSeen = preload("res://scripts/shove_seen.gd")

var eid := 0                  # entity id for this round (not the player's network id)
var role := ""
var form := ""                # possessed prop type, "" = body form
var outfit := {}               # how their body looks (from the host; characters.gd)
var player_name := ""         # only set for teammates
var team := ""                # side, as the host's roster told us (arrives with the name)
var snap := false             # host: jump straight to reported positions (hits must be exact)
var net                       # the multiplayer controller (host only uses it for hits)
var game                      # ...the same, in every game: who else is there (the host's copies have both)

var _target_pos := Vector3.ZERO
var _target_yaw := 0.0
var _visual: Node3D
var _shape: CollisionShape3D
var _nameplate: Label3D
var _voice: AudioStreamPlayer3D
var _wings: Node3D   # flying: fly_sound.gd, the take-off burst and the roaring loop everyone around can hear
var _flames: CPUParticles3D        # ...and hellfire licking out from under it
var _has_state := false
# Smooth movement: we show other players a tenth of a second in the past, sliding
# between the last two positions we got, instead of chasing the newest one (which
# arrives in uneven bursts and made props look skippy).
# (Ted, Dec 17: "There is a bit of skipping, as a demon falls". Each position used to be timed by when it got HERE.
# But a position leaves the player's game whenever a picture happens to be drawn there, and the host passes the
# newest one on 20 times a second, whatever it has: so two updates 1/20 s apart here could be 1/30 or 1/15 s apart
# in the game, and the slide between them sped up and slowed down. Falling at 25 m/s that was up to 60 cm of
# skipping. Now every position carries the time it was true in the sender's own game (`at`, its physics clock), and
# the slide follows those times. `_off` turns their clock into ours: the quickest any update has ever taken to get
# here (it creeps up slowly, in case their clock runs slow). The sliding is done for every drawn picture, in
# _process, not 60 times a second. Updates sent with no time (a minion's) are timed as they arrive.)
const INTERP_DELAY := 0.1
const EXTRAPOLATE := 0.1      # s: nothing newer yet, carry on the way it was going for at most this long
const EXTRAPOLATE_ACCEL := 30.0   # m/s^2: at most this much of a turn or a fall's speeding up carries on with it
var _snaps := []          # [time it was true there (their clock), position, yaw, a disguise's roll or tip, when they rode there (-1: not), on what (_by_now)], oldest first
var _off := 0.0           # our clock minus theirs, as near as we can tell
var _off_set := false
var _off_shown := 0.0     # ...and the one the slide uses: it eases to _off (a sudden change of _off, when an update
                          # comes quicker than any before, made the picture jump a frame: 50 cm of a fast fall)
const OFF_EASE := 0.1     # s of clock change per s, at most (the slide runs 10% fast or slow while it catches up)
var _plate_h := 2.0       # nameplate height above the feet
var _aura: Node3D         # power-up particles (aura.gd); the host says which


func _ready() -> void:
	add_to_group("snow_walker")
	sync_to_physics = false
	_shape = CollisionShape3D.new()
	# No body until we know where it is: created at the map's center, a solid
	# body would sit on whoever is standing there (the demon spawn!) and then
	# fling them across the map when it snaps to its real position.
	_shape.disabled = true
	visible = false
	add_child(_shape)
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = Sfx.BUS
	_voice.unit_size = 6.0
	_voice.max_distance = 70.0
	_voice.position.y = 0.8
	add_child(_voice)
	_nameplate = Label3D.new()
	_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nameplate.no_depth_test = true    # teammates see each other through walls
	_nameplate.fixed_size = true
	_nameplate.pixel_size = 0.0012
	_nameplate.font_size = 28
	_nameplate.outline_size = 8
	_nameplate.render_priority = 6      # (always over a walk-through cloud and other see-through things: cloud_bank.gd)
	_nameplate.outline_render_priority = 5
	add_child(_nameplate)
	_aura = Aura.new()
	add_child(_aura)
	_rebuild()


# Flying (the host says): loud wing beats from wherever it is, disguised or not.
func set_crouch(on: bool) -> void:
	if _visual and _visual.get("crouching") != null:
		_visual.crouching = on
	if is_instance_valid(_old_visual) and _old_visual.get("crouching") != null:
		_old_visual.crouching = on


# Where an angel looks (character_rig.gd look).
func set_look(to: Vector2) -> void:
	for body in [_visual, _old_visual]:
		if is_instance_valid(body) and body.get("look") != null:
			body.look = to


# They ride a prop (prop_riding.gd): [its number, where on it], or []. Ours, or another's.
var ridden_on: Node3D = null
var _ridden_at := Vector3.ZERO
var _rides_it := 0.0          # 0..1: how far we draw them there, not where their own game last had them
const RIDE_IN := 0.15         # s

func rides(what: Array) -> void:
	var under: Node3D = null
	if not what.is_empty() and game != null:
		under = game.main.player if what[0] == game.my_eid else game.remotes.get(what[0])
		if not is_instance_valid(under) or str(under.get("possessed_type" if under == game.main.player else "form")) == "":
			under = null
	if under != ridden_on and under != null:
		_rides_it = 0.0
		if under == game.main.player:
			under.passes_rider(self)
	ridden_on = under
	if under != null:
		_ridden_at = what[1]


# Where they are drawn just now.
func drawn_now() -> Transform3D:
	return _drawn


var _drawn := Transform3D.IDENTITY

func _on_its_back(sm: Array, delta: float) -> void:
	if ridden_on != null and not is_instance_valid(ridden_on):
		ridden_on = null
	_rides_it = move_toward(_rides_it, 1.0 if ridden_on != null else 0.0, delta / RIDE_IN)
	if ridden_on == null:
		return
	var under: Transform3D = ridden_on.drawn_now()
	sm[0] = (sm[0] as Vector3).lerp(under * _ridden_at, _rides_it)


# A blessing just left their hand: the arm throws it (throw_layer.gd).
func throws() -> void:
	for body in [_visual, _old_visual]:
		if form == "" and is_instance_valid(body) and body.has_method("play_action"):
			body.play_action("Throw", 0.45)


# They are down on all fours (a demon's Hound Out of Hell: hound_form.gd), for so many seconds or until they are a prop: drawn so, and as low as that to
# whatever is thrown at them, on this screen as on the host's.
var _hounds := 0.0

func hounds(seconds: float) -> void:
	_hounds = clampf(seconds, 0.0, 15.0)
	_low(_hounds > 0.0)


func _run_on(delta: float) -> void:
	if _hounds <= 0.0:
		return
	_hounds -= delta
	if form != "" or _vanished or role != "demon":
		_hounds = 0.0
	if _hounds <= 0.0:
		_low(false)
		set_flying(false)   # (the fire behind them: the next word of theirs says if they fly)
	for body in [_visual, _old_visual]:
		if is_instance_valid(body) and body.get("hound") != null:
			body.hound = _hounds > 0.0


func _low(on: bool) -> void:
	if form != "" or role == "" or not _shape.shape is CapsuleShape3D:
		return
	var cap := Bodies.make_shape(role)
	if on:
		cap.height = Bodies.low_height(cap)
	_shape.shape = cap
	_shape.position.y = cap.height * 0.5


# They flap for dear life (an angel's Wing and a Prayer: hover_flap.gd), for so many seconds or until they are seen to drop.
var _hovers := 0.0
var _hover_at := 0.0       # s since it began
var _hover_y := 0.0

func hovers(seconds: float) -> void:
	_hovers = clampf(seconds, 0.0, 12.0)
	_hover_at = 0.0
	_hover_y = _drawn.origin.y
	load("res://scripts/hover_flap.gd").sounds(self, _hovers)


func _flap_on(delta: float) -> void:
	if _hovers <= 0.0:
		return
	_hovers -= delta
	_hover_at += delta
	var drops := (_hover_y - _drawn.origin.y) / maxf(delta, 0.001)
	_hover_y = _drawn.origin.y
	if form != "" or _vanished or _hover_at > 0.8 and drops > 3.5:
		_hovers = 0.0
	if _hovers <= 0.0 and has_node("HoverFlap"):
		get_node("HoverFlap").stop()
	for body in [_visual, _old_visual]:
		if is_instance_valid(body) and body.get("hovering") != null:
			body.hovering = _hovers > 0.0


# The host told us how this player (or minion) looks.
func set_outfit(o: Dictionary) -> void:
	if o == outfit:
		return
	outfit = o
	if form == "" and role != "" and not (team != "" and team != role):   # (the look of the side they are about to be on: their next word says so)
		_rebuild()


func set_flying(on: bool) -> void:
	on = on and not _vanished
	var burns := on or _hounds > 0.0 and not _vanished and form == ""
	if _visual and _visual.get("flying") != null:
		_visual.flying = on
	if is_instance_valid(_old_visual) and _old_visual.get("flying") != null:
		_old_visual.flying = on
	if on and _wings == null:
		_wings = load("res://scripts/fly_sound.gd").new()
		_wings.call("setup", true)    # (3D: unit size 10, heard to 60 m, as the old wing loop)
		add_child(_wings)
	if burns and _flames == null:
		_flames = Effects.fly_flames()
		add_child(_flames)
		_flames.position.y = 0.1
		Effects.flame_body(_flames, func() -> Array: return [_visual, form])
		Effects.tint_flames(_flames, Characters.trail_color("demon", outfit))
	if _flames:
		_flames.emitting = burns
	if _wings:
		_wings.set("on", on)   # (a burst on take-off, the loop fading in and out: fly_sound.gd)


# Which power-up's aura to show ("" for none). Never anything while it's vanished.
func set_aura(kind: String) -> void:
	if _aura:
		var k := "" if _vanished else kind
		if k != _aura.kind and k != "":
			print("[aura] %s (%s) shows %s" % [role, form if form != "" else "own body", k])
		_aura.set_kind(k)


func set_name_for_teammate(n: String) -> void:
	player_name = n
	if _nameplate:
		_nameplate.text = _shown_name()


func _shown_name() -> String:
	return (str(guise["as"]) if guise_named else "") if guise_seen else "" if role != "" and team != "" and team != role else player_name


# Skin Swap, on the host's own screen (net_game.gd "a borrowed skin"; the others' games are simply told of an angel): this demon is as tall as an angel, for
# whatever hits it; and, `seen`, looks like the one in `as_who` ({"as": name, "outfit": ...}; {}: itself again). `named`: the name as well (not
# through a wall: net_game.gd _who_sees).
var guise := {}
var guise_seen := false
var guise_named := false

func set_guise(as_who: Dictionary, seen: bool, named: bool) -> void:
	seen = seen and not as_who.is_empty()
	if named != guise_named:
		guise_named = named
		_nameplate.text = _shown_name()
	if as_who == guise and seen == guise_seen:
		return
	guise = as_who
	guise_seen = seen
	_rebuild()


# Invisible demon (Invisibility): gone from view until updates about it resume.
# (Only seen by angels: they also stop getting its position meanwhile.)
var _vanished := false
var _vanish_left := 0.0
var unseen_for := 0.0      # s: ...to the angels, and we are on their side: we see them, but nothing may stop at them (door_leaf.gd unseen)
var _vanished_at := -INF
const VANISH_LATE := 0.5   # s: positions sent before the word that they vanished may still come in for this long


func vanish(seconds := 7.0) -> void:
	_vanished = true
	_forget_going()
	_vanish_left = seconds
	_vanished_at = _here()
	if _aura:
		_aura.set_kind("")
	set_flying(false)   # (no update comes to say so while it's gone: the fire and the wings would stay behind)
	if _visual:
		_visual.visible = false
	if is_instance_valid(_old_visual):
		_old_visual.visible = false
	_nameplate.visible = false
	if not snap:
		_shape.disabled = true   # nothing there to bump into on this screen
	else:
		_let_us_by(true)


static func _here() -> float:
	return Time.get_ticks_usec() / 1000000.0


# `at`: when this was true, by the sender's clock (net_game.tick_time()); -1: not known (timed as it arrives).
# `ride_at`: they stood there on a belt or in a cabin at this moment, Rides.host_now() (-1: they don't ride). See _by_now.
func apply_state(pos: Vector3, yaw: float, new_form: String, new_role: String, at := -1.0, ride_at := -1.0) -> void:
	if _vanished and not snap:
		if new_role == role and _here() - _vanished_at < VANISH_LATE:
			return   # (it would show them again, standing where they vanished, till the time is up)
		_unvanish()
		_snaps.clear()            # reappear where it is now, no slide from where it vanished
	_target_pos = pos
	_target_yaw = yaw
	var here := _here()
	_told_at = here
	if at >= 0.0:
		var lag := here - at
		if not _off_set:
			_off = lag
			_off_shown = lag
			_off_set = true
			_snaps.clear()        # (the first update with a time: the slide starts from it)
		elif lag < _off:
			_off = lag
		else:
			_off += (lag - _off) * 0.01
	else:
		at = here - _off           # (no time with it: as if it had come the quickest way, which doesn't move _off)
	if not _snaps.is_empty() and at < float(_snaps[-1][0]) - 0.0001:
		at = -1.0                  # (older than one we have: arrived out of order. Its look still counts, below.)
	else:
		# Snap on big jumps (respawns, teleports): sliding across the map would drag
		# anyone in the way along with it. (Faster than anyone moves: a fall is 30 m/s at most.)
		var jump := _snaps.is_empty() or (_snaps[-1][1] as Vector3).distance_to(pos) > maxf(3.0, 40.0 * (at - float(_snaps[-1][0])))
		if not _has_state or jump:
			_snaps.clear()
			_forget_going()
			_rides_by = -1.0
			global_position = pos
			rotation.y = yaw
			if _visual:
				_visual.top_level = false
			if not _has_state:
				_has_state = true
				_shape.disabled = false
				visible = true
		if not _snaps.is_empty() and absf(at - float(_snaps[-1][0])) <= 0.0001:
			_snaps[-1] = [at, pos, yaw, _pose_to, ride_at, null]   # (the same moment again: the newer word on it)
		else:
			_snaps.append([at, pos, yaw, _pose_to, ride_at, null])   # (set_pose, next, says if it has turned since)
		while _snaps.size() > 20:
			_snaps.pop_front()
	if snap:
		# The host's copy: the body sits exactly where the player last said (hits are
		# judged here), while what the host SEES slides smoothly like everyone else.
		global_position = pos
		rotation.y = yaw
	if new_form != form or new_role != role:
		var first := role == ""
		form = new_form
		role = new_role
		collision_mask = (collision_mask & ~CloudStep.LAYER) | CloudStep.feels(role)   # (the host tries what they stand on with this body: net_game.gd _held_up)
		_rebuild()
		# (a demon among demons, as the round begins: up out of the ground. Angels aren't told of them till just before the hunt)
		if first and role == "demon" and form == "" and game != null and game.main.get("role") == "demon" and game.main.state == game.main.State.HIDING:
			load("res://scripts/arrivals.gd").climb(_visual, game.main.fx_parent(), pos)
	if snap:
		_body_rides()


# Host: this demon was caught while invisible. It's an angel now, and angels are never hidden.
func show_again() -> void:
	if _vanished:
		_vanish_left = 0.0
		_unvanish()


func _unvanish() -> void:
	_vanished = false
	if _visual:
		_visual.visible = not is_instance_valid(_old_visual)   # (still waiting for its body: the old one shows)
	if is_instance_valid(_old_visual):
		_old_visual.visible = true
	_nameplate.visible = true
	_shape.disabled = false
	_let_us_by(false)


# The host's copy keeps its body (hits are judged by it), but an angel who hosts walks and looks right through it, as every other
# angel does (Dec 27: they bumped into somebody who wasn't to be seen).
func _let_us_by(on: bool) -> void:
	if snap and net != null and is_instance_valid(net.main.player):
		net.main.player.let_by(self, on)


func _exit_tree() -> void:
	if _vanished:
		_let_us_by(false)


func _rebuild() -> void:
	# (a new look for the same body: the body on show stays until the new one is built, scripts/body_builder.gd)
	var looks_role := "angel" if guise_seen else role
	var same_body := form == "" and role != "" and _visual_role == looks_role and is_instance_valid(_visual) \
			and _visual.get("pending") != null
	if same_body and is_instance_valid(_old_visual):
		_visual.queue_free()   # (the one before was still waiting for its body, hidden: the old body stays on show)
	elif same_body and str(_visual.get("pending")) == "":
		_old_visual = _visual
	else:
		_drop_old()
		if is_instance_valid(_visual):
			_visual.queue_free()
	_visual = null
	if _heard != null:
		_heard.end()
		_heard = null
	ball = BallSeen.new(self, form) if Bounce.bounces(form) else null
	_forget_going()
	if role == "":
		return
	var h: float
	if form != "":
		_visual = PropLib.make_visual(form)
		_shape.shape = PropLib.make_shape(form)
		h = PropLib.height(form)
	else:
		_visual = Bodies.make(looks_role, guise["outfit"] if guise_seen else outfit)
		_shape.shape = Bodies.make_shape("angel" if not guise.is_empty() else role)
		h = Bodies.height_for("angel" if not guise.is_empty() else role)
		if str(_visual.get("pending")) != "" and _visual.has_signal("body_ready"):
			if _old_visual != null:
				_visual.visible = false   # (its stand-in isn't shown: the old body is, until this one is ready)
			_visual.body_ready.connect(_on_body_ready.bind(_visual), CONNECT_ONE_SHOT)
		else:
			_drop_old()
	_visual_role = looks_role if form == "" else ""
	_shape.transform = Transform3D(Basis(), Vector3.UP * h / 2.0)   # (a prop's box lies as its pose says: set_pose)
	# (Ted, Nov 28: "weird size distribution". Every other player's demon was drawn angel-sized: the pose
	# below was written over the body's whole transform each frame, and a demon's body is built scaled down
	# to 60%. Your own was right, so everyone saw a different mix. The pose goes on top of how it was built.)
	_built = _visual.transform
	_pose_said = Transform3D(Basis(), Vector3.INF)   # (its next pose counts, the same or not: the box is back upright)
	_pose_to = Transform3D.IDENTITY
	for s: Array in _snaps:
		s[3] = _pose_to   # (how the last look lay isn't how this one does)
		s[5] = null
	add_child(_visual)
	if form != "":
		PropLib.corners(form, _visual, _built)   # (for _on_the_ground, now that it is as it was built: not first asked in the middle of a bounce)
	_plate_h = h + 0.35
	_nameplate.position = Vector3(0, _plate_h, 0)
	_nameplate.text = _shown_name()
	_nameplate.modulate = Color(1.0, 0.92, 0.6) if looks_role == "angel" else Color(1.0, 0.5, 0.45)


var _old_visual: Node3D          # the body on show while its new look is still being built
var _visual_role := ""           # the team _visual's body was made for ("" for a prop)


func _drop_old() -> void:
	if is_instance_valid(_old_visual):
		_old_visual.queue_free()
	_old_visual = null


func _on_body_ready(v: Node3D) -> void:
	if v != _visual:
		return
	_drop_old()
	_visual.visible = not _vanished


# The moment the picture now being made shows. The clock itself is read when our turn comes in a picture, later by however long
# the physics step before it took: 5 ms of that was a runner 3 cm to and fro (Dec 26; as darkhouse.gd shown()).
const CLOCK_EASE := 0.5      # of what it is off by, a second
const CLOCK_JUMP := 0.06     # s off: set at once
static var _moment := -1.0e9
static var _moment_in := -1

static func _picture(delta: float) -> float:
	if Engine.get_process_frames() != _moment_in:
		_moment_in = Engine.get_process_frames()
		_moment += delta
		var off := _here() - _moment
		_moment += off if absf(off) > CLOCK_JUMP else off * minf(CLOCK_EASE * delta, 1.0)
	return _moment


# ---- On a belt, or in a cabin of the big wheel (Dec 25: rides.gd) ----
# The goods beside them go by the clock, so they are where they are now; a player is drawn as they were a moment ago, 10 to 30 cm of
# belt behind: that would give a disguise away. So each update is taken on by the belt from its moment to now, as far as the walls let
# that body, and only what they do by themselves is a moment old.
const RIDES_IN := 0.25       # s it takes to go over to that as they step on, and back as they step off (a first guess)
var _rides_by := -1.0        # how far over to it they are, 0..1; -1: not drawn yet since they turned up
var _taken := Vector3.ZERO   # how much further it has them now...
var _taken_turn := 0.0       # ...and turned


# An update, taken on to now ([]: they stood on nothing that goes anywhere).
func _by_now(s: Array) -> Array:
	if s[4] < 0.0:
		return []
	if s[5] == null or not (s[5].is_empty() or (is_instance_valid(s[5][0]) and s[5][0].is_inside_tree())):
		var solid := Rides.box_of(form, PropLib.lying((s[3] as Transform3D).basis)) if form != "" else Bodies.solid(role, _crouched())
		s[5] = Rides.aboard(get_tree(), Transform3D(Basis(Vector3.UP, s[2]), s[1]), solid[0], solid[1], s[4])
	if s[5].is_empty():
		return []
	var xf := Rides.aboard_now(s[5], _till_it_went(s, Rides.host_now()) if form != "" else Rides.host_now())
	return [s[0], xf.origin, s[2] + wrapf(xf.basis.get_euler().y - s[2], -PI, PI), s[3]]


# They look like a thing that stood on goods, and those are gone on this screen, before word comes that they fall (Dec 26: the belt under them
# took them on till then, up to 0.3 m through the air, where a real one falls straight down). They go no further than they were as it went.
var _it_went := -1.0         # when, by the host's clock (-1: it is there)

func _till_it_went(s: Array, t: float) -> float:
	var r: Node3D = s[5][0]
	var seat: Dictionary = s[5][1]
	if seat.has("on"):
		if Rides.goods(get_tree(), instance_from_id(seat["on"])).is_empty():
			if _it_went < 0.0:
				_it_went = t
			seat["till"] = minf(seat["till"], r.own(_it_went))
		elif s[4] > _it_went:
			_it_went = -1.0
	elif _it_went >= 0.0:
		if not r.on_its_floor(s[1], s[4]):
			return minf(t, maxf(_it_went, s[4]))
		if s[4] > _it_went:
			_it_went = -1.0
	return t


# Does a wall hold them up there, as far as we have heard?
func ride_waits() -> bool:
	if _snaps.is_empty() or _by_now(_snaps[-1]).is_empty():
		return false
	var on: Array = _snaps[-1][5]
	return on[0].waited(on[1], on[0].own(Rides.host_now())) >= 0.0


# To whoever stands on them: a prop that rides, as a real one is (Rides.goods). In their own body nobody can stand on them.
func ridden_as_goods() -> Array:
	if form == "" or _snaps.is_empty() or _by_now(_snaps[-1]).is_empty():
		return []
	var on: Array = _snaps[-1][5]
	on[1]["from"] = on[0].own(on[2])
	return [on[0], on[0]._part_of(on[1]), get_instance_id(), on[1]]


func _crouched() -> bool:
	return is_instance_valid(_visual) and _visual.get("crouching") == true


# Host: the body itself, which hits are judged on, is where it is now as well.
func _body_rides() -> void:
	var to := _by_now(_snaps[-1]) if not _snaps.is_empty() else []
	if not to.is_empty():
		global_position = to[1]
		rotation.y = to[2]


# As _smoothed, and taken on by what they ride.
func _shown(delta: float) -> Array:
	var rt := _picture(delta) - _off_shown - INTERP_DELAY
	_drawn_at = rt
	if ball != null:
		ball.hears(_snaps)
	var sm := _on_its_arc(_between(_snaps, rt), rt)
	var i := _snaps.size() - 1
	while i > 0 and rt < float(_snaps[i - 1][0]):
		i -= 1
	var b := _by_now(_snaps[i])
	var a := _by_now(_snaps[i - 1]) if i > 0 else b
	if not b.is_empty() and not a.is_empty():
		var with := [a, b] if i > 0 else [b]
		if i > 1:
			var c := _by_now(_snaps[i - 2])
			if not c.is_empty():
				with.push_front(c)
		var to := _between(with, rt)
		_taken = to[0] - sm[0]
		_taken_turn = wrapf(to[1] - sm[1], -PI, PI)
	elif not b.is_empty() or not a.is_empty():   # (just on it, or just off)
		var at: Array = _snaps[i] if a.is_empty() else _snaps[i - 1]
		var to := b if a.is_empty() else a
		_taken = to[1] - at[1]
		_taken_turn = wrapf(to[2] - at[2], -PI, PI)
	var on := 0.0 if b.is_empty() else 1.0
	_rides_by = on if _rides_by < 0.0 else move_toward(_rides_by, on, delta / RIDES_IN)
	if _rides_by <= 0.0:
		return sm
	return [sm[0] + _taken * _rides_by, sm[1] + _taken_turn * _rides_by, sm[2]]


# Where this player was INTERP_DELAY seconds ago (by their clock), between the two updates around then.
func _smoothed(moment := -1.0) -> Array:
	var rt := (moment if moment >= 0.0 else _here()) - _off_shown - INTERP_DELAY
	return _on_its_arc(_between(_snaps, rt), rt)


# Looking like a ball they bounce, and between two words of them it goes as a ball does: ball_seen.gd.
var ball: RefCounted = null

func _on_its_arc(sm: Array, rt: float) -> Array:
	if ball == null or rt <= float(_snaps[0][0]):
		return sm
	var i := _snaps.size() - 1
	while i > 0 and rt < float(_snaps[i][0]):
		i -= 1
	var on := rt - float(_snaps[i][0])
	var y: float = ball.high(_snaps[i], on) if i < _snaps.size() - 1 else ball.ahead(minf(on, EXTRAPOLATE))
	return sm if is_nan(y) else [Vector3(sm[0].x, y, sm[0].z), sm[1], sm[2]]


func _between(snaps: Array, rt: float) -> Array:
	if snaps.size() == 1 or rt <= snaps[0][0]:
		return [snaps[0][1], snaps[0][2], snaps[0][3]]
	var a: Array = snaps[-2]
	var b: Array = snaps[-1]
	if rt >= float(b[0]):
		# nothing newer yet (a late update): carry on a moment the way it was going, speeding up as it was (a fall
		# keeps falling faster), then hold
		var ahead := minf(rt - float(b[0]), EXTRAPOLATE)
		var span := maxf(float(b[0]) - float(a[0]), 0.001)
		if (b[1] as Vector3).distance_to(a[1]) > 40.0 * span:
			return [b[1], b[2], b[3]]
		var vel: Vector3 = ((b[1] as Vector3) - (a[1] as Vector3)) / span
		var acc := Vector3.ZERO
		if snaps.size() >= 3:
			var c: Array = snaps[-3]
			var span0 := maxf(float(a[0]) - float(c[0]), 0.001)
			acc = ((vel - ((a[1] as Vector3) - (c[1] as Vector3)) / span0) / (0.5 * (span + span0))).limit_length(EXTRAPOLATE_ACCEL)
			# (What has braked stands: it doesn't go back the way it came, nor up from where it landed. Dec 27: with the next word late, a
			# crate that had just come to rest went back 25 cm on others' screens, and there again. A real one never does.)
			acc.y = minf(acc.y, 0.0)
			var went := Vector3(vel.x, 0.0, vel.z)
			var brakes := Vector3(acc.x, 0.0, acc.z)
			vel += acc * span * 0.5   # (the slope between the last two was their middle's; now is at the last one)
			var goes := Vector3(vel.x, 0.0, vel.z)
			if brakes.dot(went) <= 0.0 and brakes != Vector3.ZERO:
				var on := 0.0 if goes.dot(went) <= 0.0 else minf(ahead, -goes.dot(goes) / minf(goes.dot(brakes), -0.0001))   # s till it stands
				var flat := goes * on + brakes * (0.5 * on * on)
				return [Vector3(b[1].x + flat.x, b[1].y + vel.y * ahead + acc.y * (0.5 * ahead * ahead), b[1].z + flat.z), b[2], b[3]]
		return [(b[1] as Vector3) + vel * ahead + acc * (0.5 * ahead * ahead), b[2], b[3]]
	for i in range(snaps.size() - 1, 0, -1):
		a = snaps[i - 1]
		b = snaps[i]
		if rt >= a[0]:
			var f: float = (rt - a[0]) / maxf(b[0] - a[0], 0.001)
			return [(a[1] as Vector3).lerp(b[1], f), lerp_angle(a[2], b[2], f), _turning(a[3], b[3], f)]
	return [snaps[-1][1], snaps[-1][2], snaps[-1][3]]


# How a disguise lies between two updates: turned about its middle, as it rolls. (About its foot, as Transform3D.interpolate_with does
# it, a ball going fast bobbed 3 cm into the floor and out again on others' screens, and a real one doesn't. Dec 26)
func _turning(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	var t := a.interpolate_with(b, f)
	if form != "" and not a.basis.is_equal_approx(b.basis):
		var mid := Vector3(0.0, PropLib.height(form) * 0.5, 0.0)
		t.origin = (a * mid).lerp(b * mid, f) - t.basis * mid
	return t


# It was coming down, and nothing newer has come: it falls on for a moment (_between), but not into what lies under it. (Dec 26: with
# word late as it landed, others saw a ball deep in the floor, or right through it. A real one never is.)
func _not_through(sm: Array) -> void:
	var to: Vector3 = sm[0]
	var last: Vector3 = _snaps[-1][1]
	if _snaps.size() < 2 or to.y >= last.y or last.y >= (_snaps[-2][1] as Vector3).y or not _by_now(_snaps[-1]).is_empty():
		return   # (nor is it a fall when what they ride goes down with them: its body is up to a step behind the picture)
	var q := PhysicsRayQueryParameters3D.create(Vector3(to.x, last.y + 0.3, to.z), to, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit["normal"].y > 0.5:
		sm[0] = Vector3(to.x, hit["position"].y, to.z)


# Placed for every drawn picture (see INTERP_DELAY): the look only. The host's own copy keeps its body where the
# player last said (hits are judged there); everyone else's body follows the look.
func _process(delta: float) -> void:
	if not _has_state or _snaps.is_empty():
		return
	_off_shown = _off if absf(_off - _off_shown) > 1.0 else move_toward(_off_shown, _off, delta * OFF_EASE)
	var sm := _shown(delta)
	_not_through(sm)
	if _going != null:
		sm = _going.drawn(delta, sm, _snaps)
		if _going.over:
			_forget_going()
		if not snap:   # (what is seen of them is what is run into here, as it is of a real one)
			_box_lies(sm[2] if _going != null else _pose_to)
	_on_its_back(sm, delta)
	_flap_on(delta)
	_run_on(delta)
	_drawn = Transform3D(Basis(Vector3.UP, sm[1]), sm[0])
	_pose = sm[2]
	if form != "" and PropLib.TYPES.has(form) and not PropLib.is_fixed(form):
		if _heard == null:
			_heard = KnockHeard.new(self, form)
		_heard.drawn(_snaps, _drawn_at, Transform3D(Basis(Vector3.UP, sm[1]), sm[0]) * _pose * Vector3(0.0, PropLib.height(form) * 0.5, 0.0), _going != null)
	if snap:
		if _visual:
			_visual.top_level = true
			_visual.global_transform = Transform3D(Basis(Vector3.UP, sm[1]), sm[0]) * _pose * _built
			if is_instance_valid(_old_visual):
				_old_visual.top_level = true
				_old_visual.global_transform = _visual.global_transform
			_nameplate.global_position = sm[0] + Vector3.UP * _plate_h
		return
	global_position = sm[0]
	rotation.y = sm[1]
	if _visual and not _visual.top_level:
		_visual.transform = _pose * _built
		if is_instance_valid(_old_visual):
			_old_visual.top_level = false
			_old_visual.transform = _visual.transform


# Looking like a loose prop they land, run into things and go over as one, and are heard to (knock_heard.gd).
var _heard: RefCounted = null
var _drawn_at := 0.0         # the moment they are drawn at, by their clock


# Something loose has been shoved, from there (main.gd _tell_shove): was it them?
func shoved_there(at: Vector3, push: Vector3) -> void:
	if lies_there(at):
		_heard.may_go(push)


# Looking like a loose prop, are they there (their middle), by the last we heard?
func lies_there(at: Vector3) -> bool:
	if _heard == null or _snaps.is_empty():
		return false
	var mid := Vector3.UP * PropLib.height(form) * 0.5
	return _snaps.slice(-3).any(func(s: Array) -> bool: return (s[1] + Basis(Vector3.UP, s[2]) * ((s[3] as Transform3D) * mid)).distance_to(at) < KnockHeard.REACH)


# The instrument they look like is knocked (net_game.gd knocked_there).
func rings(ring: Dictionary) -> void:
	_heard.rings(ring)


# A blast, which every screen works out for itself (main.gd _blast_props).
func blown(push_at: Callable) -> void:
	if _heard != null and not _snaps.is_empty():
		var push: Vector3 = push_at.call(_snaps[-1][1])
		if push != Vector3.ZERO:
			_heard.may_go(push.limit_length(30.0))   # (as main.gd _send_off)
			sets_off(push.limit_length(30.0))


# Shoved, they set off at once on this screen too, as a real prop does (shove_seen.gd: their own game's word comes later). null: they are drawn by that.
var _going: RefCounted = null
var _told_at := -INF         # when we last heard of them


# How far from their middle is that? (INF: they look like no loose prop)
func off_from(at: Vector3) -> float:
	if _snaps.is_empty() or _vanished or form == "" or not PropLib.TYPES.has(form) or PropLib.is_fixed(form):
		return INF
	if _going != null and _going.making:
		return _going.near(at)
	var s: Array = _snaps[-1]
	return (s[1] + Basis(Vector3.UP, s[2]) * ((s[3] as Transform3D) * (Vector3.UP * PropLib.height(form) * 0.5)) as Vector3).distance_to(at)


# ...and how far may it be to be them?
func may_be_off() -> float:
	return ShoveSeen.HERE_GOING if _going != null and _going.making else ShoveSeen.HERE


func sets_off(push: Vector3) -> void:
	if push == Vector3.ZERO or not _has_state or _vanished or _visual == null or not is_inside_tree():
		return
	if _going == null or not _going.making:
		if not ShoveSeen.lies_still(_snaps):
			return   # (on their own way: the shove only puts them off it)
		_forget_going()
		var going := ShoveSeen.new(self, form, _smoothed())
		if not going.stands():
			going.end()
			return
		_going = going
	_going.hit(push)
	if _heard != null:
		_heard.set_off_here()


# s since a shove last set them off here (INF: they are drawn by their own game's word)
func set_off_for() -> float:
	return _going.since() if _going != null and _going.making else INF


# Going with a shove on this screen, as the real prop would be by now (player.gd and minion.gd have the same)? What falls or slides against them asks.
# (Jan 2: they never said so here. A crate that went over against a barrel waited till a real one had given way, and lay down at once against
# somebody who looked like one.)
func goes_with_a_shove() -> bool:
	var k := goes_by_knock()
	return k != null and not k.resting


func goes_by_knock() -> Node:
	return _going.knock() if _going != null else null


# Where the real prop would stand just now, on the way a shove sends them here (look_alikes.gd; null: nothing does). The host's copy of their body is still where
# their own game last had them, and everybody else's where the last picture drew them.
func goes_at() -> Variant:
	return _going.stands_at() if goes_by_knock() != null else null


func heard_from() -> float:
	return _here() - _told_at


func _forget_going() -> void:
	if _going != null:
		_going.end()
		_going = null


func _physics_process(delta: float) -> void:
	if snap and _has_state:
		_body_rides()
	if _going != null:
		_going.step(delta)
	unseen_for = maxf(unseen_for - delta, 0.0)
	if _vanished:
		_vanish_left -= delta
		if _vanish_left <= 0.0:
			_unvanish()
		elif _visual:
			_visual.visible = false
			if is_instance_valid(_old_visual):
				_old_visual.visible = false


# Their disguise did its thing (E): the n-th press since they became it. 0: they took the same kind of prop again, so
# it's as new. Below 0: how it stands after -n presses, all before our time (put there, not played).
func play_anim(n: int) -> void:
	if _visual == null or form == "":
		return
	if n > 0:
		PropLib.PropAnims.press(_visual, form, n)
		return
	_rebuild()
	PropLib.PropAnims.set_state(_visual, form, -n)


# A disguise's roll or tip (Ted, Nov 27), relative to where it stands. Kept with the position it came with and drawn just as
# that is (_smoothed): eased toward each new one, it was out of step with where it was, and the last small rocks of a shoved
# crate were ironed out: it stood still half a second before the real one did (Dec 22).
var _pose := Transform3D.IDENTITY
var _pose_to := Transform3D.IDENTITY
var _pose_said := Transform3D.IDENTITY   # ...as it came
var _built := Transform3D.IDENTITY   # the body or disguise as it was built (a demon's body: scaled down)


# How far off the ground it stands on it may be drawn. (Dec 22: one sent as 2 m down was nowhere to be seen, and never found.)
# Going by the corners of the boxes round it, which are lower than it is itself, an honest one is at most 0.43 of its height
# down (a trowel, going over) and 0.24 m up (a bed): measured for all 432 props. Something of it shows at the very least.
const POSE_SUNK := 0.45      # of how tall it is, turned like that
const POSE_RAISED := 0.5     # m

func _on_the_ground(t: Transform3D) -> Transform3D:
	var h := PropLib.height(form)
	var lift := (t * Vector3(0.0, h * 0.5, 0.0)).y - h * 0.5
	var to := clampf(lift, -POSE_SUNK * h, POSE_RAISED)
	if not t.basis.is_equal_approx(Basis()) and is_instance_valid(_visual) and _visual.is_inside_tree():
		var r := PropLib.reaches(PropLib.corners(form, _visual, _built), t)
		to = clampf(lift, lift - r.x - POSE_SUNK * (r.y - r.x), lift - r.x + POSE_RAISED)
	t.origin.y += to - lift
	return t


func set_pose(t: Transform3D) -> void:
	if t == _pose_said and form != "":
		return
	_pose_said = t
	_pose_to = t if form != "" else Transform3D.IDENTITY
	if form != "" and PropLib.TYPES.has(form) and t.is_finite():
		_pose_to = _on_the_ground(t)
	if not _snaps.is_empty():
		_snaps[-1][3] = _pose_to
		_snaps[-1][5] = null
	if form != "" and PropLib.TYPES.has(form) and _pose_to.basis.is_finite():
		# (Dec 14) its box lies the way it is drawn (up on edge through a gap, knocked over), so a shot at what you
		# see hits what is there: the host judges hits on this body
		if _going == null or snap:
			_box_lies(_pose_to)


func _box_lies(pose: Transform3D) -> void:
	var b := PropLib.lying(pose.basis)
	var xf := Transform3D(b, Vector3.UP * PropLib.half_tall(form, b))
	if not _shape.transform.is_equal_approx(xf):
		_shape.transform = xf


# Its box to a door swinging at it (door_leaf.gd): as it is drawn, rocking and all, as a real one's is.
func solid_shape() -> Array:
	return PropLib.solid_shape(form, Transform3D(global_basis, global_position), _pose if _going != null and not snap else _pose_to)


# What has to have room where the host's Teleport puts them (as player.lands_as).
func lands_as() -> Array:
	return Bodies.solid(role) if form == "" else TeleportSpot.disguise(form, rotation.y, _shape.basis, _pose_to.basis.y.angle_to(_shape.basis.y) > 0.1)


func play_taunt(taunt_name: String, forced := false) -> void:
	if not _has_state and not snap:
		# (an angel who waits out the hiding hears the demons giggle, but isn't told where they are: it comes from nowhere)
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			global_position = cam.global_position + Vector3.UP * 4.0
	Taunts.whole_again(_voice)
	Sfx.put(_voice, Taunts.stream(taunt_name))
	_voice.pitch_scale = randf_range(0.96, 1.04) * Taunts.pitch(taunt_name)
	_voice.play()
	if forced:
		Taunts.cut_short(_voice, Taunts.FORCED_PART)


# Host only: a real projectile hit this player.
func take_hit(damage: int, by: Node = null) -> bool:
	if net == null or role != "demon":
		return false
	return net.on_remote_hit(self, damage, by)


# Host only: a projectile this player threw hit a demon.
func confirm_hit() -> void:
	if net:
		net.on_remote_confirm(self)
