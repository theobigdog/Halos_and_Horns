# The title screen's chase (Ted, Dec 11: "Would it be possible to have the Angel chase the demon, every now and then, on
# the main menu screen? It could fire at him and miss a bunch, then catch the demon, and then walk off. Then they'd both
# respawn on the menu screen and the cycle would repeat eventually.").
# A Node3D on title_stage.gd's set (main.gd adds it once the set is built). Two real bodies in stock looks (a matching
# set per team, not the ones the player wears: those stand in front), made ONCE through Bodies.make (body_builder.gd
# builds them in the background; until then they wait unseen) and reused every time. Every 45-90 s, while the main
# menu panel is up: the demon bolts out from behind the menu (the Den's side) with the angel after him, throwing
# blessings in the look of the angel's own (projectile.gd `showcase`: it hits nothing, hurts nothing, makes no sound;
# nothing here touches gameplay or the network) that land beside or past him as he dodges; he swings round toward us,
# she runs him down and catches him with one at point-blank range, he goes down, gets up, and she walks him off into
# the chapel (redeemed). Between runs both are hidden and not processed. Anything else opening over the menu (a dialog, the
# Wardrobe, the lobby) calls a run off and puts it back for later.
extends Node3D

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Projectile = preload("res://scripts/projectile.gd")
const Blessings = preload("res://scripts/blessings.gd")

const EVERY := Vector2(45.0, 90.0)   # seconds from one run's start to the next
const FIRST_AT := 14.0               # the first, after the menu shows
const THROWS := [1.4, 2.6, 3.8, 4.9] # seconds into the run (the first comes out from behind the menu)
const THROW_TIME := 0.55
const MISSES := [Vector2(1.3, 0.4), Vector2(-1.1, 1.2), Vector2(0.2, 2.6), Vector2(1.5, -0.6)]   # (to his side, ahead)
const FLIGHT := 0.5
const ARC := 0.7
const CATCH_TIME := 6.6              # he's caught this long into the run...
const CATCH_AT := Vector2(-0.9, 1.5) # ...about here (in the open, between the two standing in front)
# How far behind him the angel is (on his own track) through the run: she gains, falls back as she stops to throw,
# gains again, and closes the last few metres in a rush. [seconds, metres], eased between.
const GAP := [[0.0, 4.5], [1.4, 3.4], [1.95, 4.6], [2.6, 3.8], [3.15, 5.0], [3.8, 4.1], [4.35, 5.2], [4.9, 4.3],
	[5.45, 4.8], [6.6, 1.1]]
const WALK_SPEED := 1.5
# The demon's run on the ground (x, z), stage coordinates: out from behind the menu across the back, round toward us.
const RUN := [Vector2(14, -6.5), Vector2(6, -5.5), Vector2(-1, -5.0), Vector2(-5.5, -3.5), Vector2(-5.5, -1.0),
	Vector2(-3.0, 1.0), Vector2(-0.9, 1.5), Vector2(1.5, 1.7)]
const DOOR := Vector3(-9.6, 0, -6.4)  # the chapel's open door: he's walked in there, redeemed

var main: Node
var angel: Node3D
var demon: Node3D
var kind := "holy_light"             # the angel's blessing (its outfit's own, else Holy Light)
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _next := FIRST_AT
var _phase := ""                     # "" (waiting), "chase", "caught", "walk"
var _pt := 0.0                       # time in this phase
var _pts := PackedVector3Array()     # the run, sampled
var _len := PackedFloat32Array()     # ...and the distance along it at each sample
var _sd := 0.0                       # how far along the run the demon is
var _sa := 0.0                       # ...and the angel (on the same track, behind him)
var _vd := 4.0                       # his speed: the run to CATCH_AT in CATCH_TIME
var _throw_i := 0
var _shots: Array = []               # [projectile, from, to, age, side]
var _cues: Array = []                # [time in phase, Callable] for the catch


func _init(m: Node = null) -> void:
	main = m


func _ready() -> void:
	# (a seed of the day: the same pair all day, another pair tomorrow)
	_rng.seed = int(Time.get_unix_time_from_system() / 86400.0) * 7919 + 17
	_sample_run()
	var best := 0
	for i in _pts.size():
		if Vector2(_pts[i].x, _pts[i].z).distance_to(CATCH_AT) < Vector2(_pts[best].x, _pts[best].z).distance_to(CATCH_AT):
			best = i
	_vd = _len[best] / CATCH_TIME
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


# A stock look for the team: one of the Wardrobe's matching sets, not the one the player wears (else Amari / Krampus).
func _pick(role: String, worn: Dictionary) -> Dictionary:
	var own := str((worn.get(role, {}) as Dictionary).get("head", ""))
	var sets: Array = Characters.matching_sets(role).filter(func(e): return str(e[1].get("head", "")) != own)
	if sets.is_empty():
		return Characters.default_outfit(role)
	return (sets[_rng.randi_range(0, sets.size() - 1)][1] as Dictionary).duplicate()


func _rest(b: Node3D) -> void:
	b.visible = false
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.position = Vector3(30, 0, -10)


func _wake(b: Node3D, at: Vector3) -> void:
	b.position = at
	b.process_mode = Node.PROCESS_MODE_INHERIT
	b.visible = true


static func _built(b: Node) -> bool:
	return is_instance_valid(b) and (not ("pending" in b) or str(b.get("pending")) == "")


func _menu_up() -> bool:
	return main == null or (main.menu_panel != null and main.menu_panel.visible)


func _process(delta: float) -> void:
	_t += delta
	if not _menu_up():
		if _phase != "":
			_stop()
		_next = maxf(_next, _t + _rng.randf_range(10.0, 20.0))
		return
	if _phase == "":
		if _t >= _next:
			if _built(angel) and _built(demon):
				_start()
			else:
				_next = _t + 5.0
		return
	_pt += delta
	match _phase:
		"chase":
			_chase(delta)
		"caught":
			while not _cues.is_empty() and _pt >= _cues[0][0]:
				var c: Callable = _cues.pop_front()[1]
				c.call()
			_face(angel, demon.position - angel.position, delta)
			if _cues.is_empty():
				_phase = "walk"
				_pt = 0.0
		"walk":
			_walk(delta)
	_fly_shots(delta)


func _start() -> void:
	_phase = "chase"
	_pt = 0.0
	_sd = 0.0
	_sa = -_gap(0.0)
	_throw_i = 0
	_wake(demon, _at(_sd))
	_wake(angel, _at(_sa))
	_face(demon, _dir(_sd), 1.0, true)
	_face(angel, _dir(_sa), 1.0, true)


func _stop() -> void:
	_phase = ""
	_cues.clear()
	for s in _shots:
		if is_instance_valid(s[0]):
			s[0].queue_free()
	_shots.clear()
	_rest(angel)
	_rest(demon)


func _chase(delta: float) -> void:
	_sd = _vd * _pt
	_sa = _sd - _gap(_pt)
	demon.position = _at(_sd)
	angel.position = _at(_sa)
	var throwing: bool = _throw_i > 0 and _pt < THROWS[_throw_i - 1] + THROW_TIME
	_face(demon, _dir(_sd), delta)
	_face(angel, demon.position - angel.position if throwing else _dir(_sa), delta)
	if _throw_i < THROWS.size() and _pt >= THROWS[_throw_i]:
		_throw(MISSES[_throw_i])
		_throw_i += 1
	if _pt >= CATCH_TIME:
		_catch()


func _gap(t: float) -> float:
	for i in range(1, GAP.size()):
		if t <= GAP[i][0]:
			var f := smoothstep(GAP[i - 1][0], GAP[i][0], t)
			return lerpf(GAP[i - 1][1], GAP[i][1], f)
	return GAP[GAP.size() - 1][1]


# A blessing that misses: thrown at where he'll be, put off to his side (x) and ahead of him (y) on his track.
func _throw(miss: Vector2) -> void:
	_act(angel, ["Throw", "Spellcast_Shoot"], THROW_TIME)
	var ahead := minf(_sd + _vd * FLIGHT + miss.y, _len[_len.size() - 1])
	var d := _dir(ahead)
	var side := Vector3(-d.z, 0.0, d.x)
	var to := _at(ahead) + side * miss.x * demon_scale() + Vector3.UP * 0.05
	_shoot(to, signf(miss.x))


func demon_scale() -> float:
	return 1.0 if not is_instance_valid(demon) else maxf(0.6, demon.scale.x)


func _shoot(to: Vector3, side: float) -> void:
	var fwd := -angel.global_basis.z.normalized()
	var from := angel.position + Vector3.UP * 1.45 + fwd * 0.35 + Vector3(fwd.z, 0, -fwd.x) * 0.25
	var p := Projectile.new()
	p.kind = kind
	p.color = Blessings.color(kind)
	p.visual_only = true
	p.showcase = true
	p.damage = 0
	p.position = from
	p.velocity = (to - from) / FLIGHT + Vector3.UP * ARC * PI / FLIGHT
	add_child(p)
	_shots.append([p, from, to, 0.0, side])


func _fly_shots(delta: float) -> void:
	var keep: Array = []
	for s in _shots:
		var p: Node3D = s[0]
		if not is_instance_valid(p):
			continue
		s[3] += delta
		var f: float = s[3] / FLIGHT
		if f >= 1.0:
			# it lands: the blessing's own flourish where it hit the ground, and he jumps away from it
			p.call("_impact_look", s[2], Vector3.UP, false)
			p.call("_leave_trail")
			p.queue_free()
			if _phase == "chase" and s[4] != 0.0:
				_act(demon, ["Dodge_Right", "Hit_B"] if s[4] > 0.0 else ["Dodge_Left", "Hit_B"], 0.45)
			continue
		p.position = (s[1] as Vector3).lerp(s[2], f) + Vector3.UP * ARC * sin(PI * f)
		p.velocity = ((s[2] as Vector3) - (s[1] as Vector3)) / FLIGHT + Vector3.UP * ARC * PI * cos(PI * f) / FLIGHT
		keep.append(s)
	_shots = keep


# Caught: one at point-blank range, down he goes, the angel cheers, he gets up, and off they walk.
func _catch() -> void:
	_phase = "caught"
	_pt = 0.0
	var at := demon.position + Vector3.UP * 0.55 * demon_scale()
	_cues = [
		[0.0, func(): _act(angel, ["Spellcast_Shoot", "Throw"], 0.6)],
		[0.18, func():
			var p := Projectile.new()
			p.kind = kind
			p.color = Blessings.color(kind)
			p.visual_only = true
			p.showcase = true
			p.damage = 0
			p.position = at
			add_child(p)
			p.call("_impact_look", at, (angel.position - demon.position).normalized(), false)
			p.queue_free()
			_act(demon, ["Hit_A"], 0.4)],
		[0.5, func(): _act(demon, ["Death_A", "Lie_Down"], 2.1)],
		[0.9, func(): _act(angel, ["Cheer"], 1.6)],
		[2.6, func(): _act(demon, ["Lie_StandUp"], 1.5)],
		[4.2, func(): pass],
	]


func _walk(delta: float) -> void:
	# he trudges off to the chapel in front, the angel a step behind him; at its door they go in
	var go := DOOR - demon.position
	go.y = 0.0
	var left := go.length()
	go = go.normalized() if left > 0.01 else Vector3.FORWARD
	demon.position += go * minf(WALK_SPEED * delta, left)
	var want := demon.position - go * 1.4 + Vector3(go.z, 0, -go.x) * 0.5
	angel.position = angel.position.move_toward(want, WALK_SPEED * 1.3 * delta)
	_face(demon, go, delta)
	_face(angel, want - angel.position if angel.position.distance_to(want) > 0.2 else go, delta)
	if left < 0.6:
		_stop()
		_next = _t + _rng.randf_range(EVERY.x, EVERY.y) - 20.0   # (counted from this run's start, about 20 s ago)


func _act(b: Node3D, names: Array, seconds: float) -> void:
	if is_instance_valid(b) and b.has_method("play_first"):
		b.play_first(names, seconds)


# Bodies face -Z: turn this one toward `d` on the ground, smoothly (or at once).
func _face(b: Node3D, d: Vector3, delta: float, now := false) -> void:
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var yaw := atan2(-d.x, -d.z)
	b.rotation.y = yaw if now else lerp_angle(b.rotation.y, yaw, 1.0 - exp(-10.0 * delta))


# The run as a smooth curve (Catmull-Rom through RUN), sampled every ~10 cm with the distance along it.
func _sample_run() -> void:
	var p: Array = RUN.map(func(v): return Vector3(v.x, 0.0, v.y))
	p.push_front(p[0] * 2.0 - p[1])
	p.push_back(p[p.size() - 1] * 2.0 - p[p.size() - 2])
	var acc := 0.0
	for i in range(1, p.size() - 2):
		for k in 40:
			var t := k / 40.0
			var q: Vector3 = 0.5 * ((2.0 * p[i]) + (-p[i - 1] + p[i + 1]) * t
					+ (2.0 * p[i - 1] - 5.0 * p[i] + 4.0 * p[i + 1] - p[i + 2]) * t * t
					+ (-p[i - 1] + 3.0 * p[i] - 3.0 * p[i + 1] + p[i + 2]) * t * t * t)
			if not _pts.is_empty():
				acc += q.distance_to(_pts[_pts.size() - 1])
			_pts.append(q)
			_len.append(acc)
	acc += (p[p.size() - 2] as Vector3).distance_to(_pts[_pts.size() - 1])
	_pts.append(p[p.size() - 2])
	_len.append(acc)


# Where on the run `s` metres along it is (before its start: straight back out the way it comes in).
func _at(s: float) -> Vector3:
	if s <= 0.0:
		return _pts[0] - _dir(0.0) * -s
	var i := _len.bsearch(s)
	if i >= _len.size():
		return _pts[_pts.size() - 1]
	if i == 0:
		return _pts[0]
	var f := (s - _len[i - 1]) / maxf(_len[i] - _len[i - 1], 0.0001)
	return _pts[i - 1].lerp(_pts[i], f)


func _dir(s: float) -> Vector3:
	var i := clampi(_len.bsearch(maxf(s, 0.0)), 1, _pts.size() - 1)
	return (_pts[i] - _pts[i - 1]).normalized()
