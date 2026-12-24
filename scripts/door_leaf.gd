# A door that opens and shuts (Ted, Dec 6 note 9). door_sets.gd builds the walls and hangs their leaves under one of
# these: each leaf is a StaticBody3D standing on its hinge line, with its look and its own box collision, so what you
# bump into is where the leaf is. E toggles it (player.gd: the one you aim at, or the nearest one in reach).
#
# Online the host says open or shut (net_game.gd: c_door -> _host_door -> s_door) and every screen swings its own
# copy toward that, so everyone sees the same door. A door is known by where it stands (`key()`), which comes from
# the map, so it is the same on every screen without numbering anything.
#
# Nobody is ever shut inside a leaf: before each step of a swing the leaf's next place is checked against every
# player (and practice bot) near it, and if it would push further into anyone it waits there until they move
# (closing or opening). A leaf already overlapping someone (they stood there as the map loaded) may still move away.
extends Node3D

const Bodies = preload("res://scripts/bodies.gd")
const Sfx = preload("res://scripts/sfx.gd")

const SWING := 0.9          # seconds from shut to open (first guess)
const REACH := 2.4          # how far from you a door can be worked (the doorway's middle, from your chest)
const HOST_SLACK := 1.6     # the host's check allows this much more (the position it has is a little old)

# [leaf body (StaticBody3D), open turn (radians, signed), box centre (leaf space), box half size]
var leaves: Array = []
var kind := "wood"          # "wood" or "iron": its sounds
var open := false           # where it is going (this is what the host sends)
var _t := 0.0               # 0 shut .. 1 open, where it is
var _was_moving := false
var _waited := false
var _snd: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("door")


# Where the door stands: its key, the same on every screen.
func key() -> Vector3:
	return global_position


# The middle of the doorway, about chest high.
func middle() -> Vector3:
	return global_transform * Vector3(0, 1.1, 0)


func toggle() -> void:
	set_open(not open)


func set_open(o: bool, snap := false) -> void:
	open = o
	if snap:
		_t = 1.0 if o else 0.0
		_pose(_t)


func is_moving() -> bool:
	return not is_equal_approx(_t, 1.0 if open else 0.0)


func _physics_process(delta: float) -> void:
	var want := 1.0 if open else 0.0
	if is_equal_approx(_t, want):
		if _t != want:
			_t = want
			_pose(_t)
		_was_moving = false
		return
	var nt := move_toward(_t, want, delta / SWING)
	if _blocked(nt):
		if not _waited:
			_waited = true
		return   # (someone is in its way: it waits for them)
	_waited = false
	if not _was_moving:
		_play(true)
	_was_moving = true
	_t = nt
	_pose(_t)
	if is_equal_approx(_t, 0.0):
		_play(false)   # (shut: the thud)


func _pose(t: float) -> void:
	var e := t * t * (3.0 - 2.0 * t)   # (eases in and out)
	for l: Array in leaves:
		var body: Node3D = l[0]
		body.rotation.y = float(l[1]) * e


# ---------------------------------------------------------------- nobody shut in

# Would the leaves at swing t push further into anybody than they do now?
func _blocked(t: float) -> bool:
	if not is_inside_tree():
		return false
	var who := _walkers()
	if who.is_empty():
		return false
	var e_now := _t * _t * (3.0 - 2.0 * _t)
	var e_next := t * t * (3.0 - 2.0 * t)
	for l: Array in leaves:
		var body: Node3D = l[0]
		var base := Transform3D(Basis(), body.position)
		for w: Array in who:
			var now := _press(global_transform * base * Transform3D(Basis(Vector3.UP, float(l[1]) * e_now)), l[2], l[3], w)
			var next := _press(global_transform * base * Transform3D(Basis(Vector3.UP, float(l[1]) * e_next)), l[2], l[3], w)
			if next > 0.0 and next > now + 0.0005:
				return true
	return false


# Everyone near: [feet, radius, height].
func _walkers() -> Array:
	var out := []
	var here := global_position
	var seen := {}
	for g in ["snow_walker", "demon"]:
		for n in get_tree().get_nodes_in_group(g):
			if not n is Node3D or seen.has(n) or not (n as Node3D).is_visible_in_tree():
				continue
			seen[n] = true
			var at: Vector3 = (n as Node3D).global_position
			if at.distance_to(here) > 5.0:
				continue
			var d := dims(n)
			out.append([at, d.x, d.y])
	return out


# A body's radius and height: a disguise is the prop's size, a body its role's.
static func dims(n: Object) -> Vector2:
	var form := ""
	for f in ["possessed_type", "form", "prop_type"]:   # (us, somebody else, a practice bot)
		var v = n.get(f)
		if v is String and v != "":
			form = v
	if form != "":
		var PropLib = load("res://scripts/prop_library.gd")   # (loaded here: the prop library loads a great deal)
		if PropLib.TYPES.has(form):
			return Vector2(PropLib.half_width(form), PropLib.height(form))
	var role = n.get("role")
	if role is String and role != "":
		return Vector2(Bodies.BODY_RADIUS * Bodies.scale_for(role), Bodies.height_for(role))
	return Vector2(Bodies.BODY_RADIUS, Bodies.height_for("angel"))


# How far a leaf (its box: centre c, half size h, in the space xf) is pressed into a standing capsule. <= 0: clear.
static func _press(xf: Transform3D, c: Vector3, h: Vector3, w: Array) -> float:
	var inv := xf.affine_inverse()
	var feet: Vector3 = w[0]
	var r: float = w[1]
	var ht: float = maxf(float(w[2]), r * 2.0)
	var best := -INF
	var n := maxi(2, int(ceil((ht - 2.0 * r) / 0.15)) + 1)
	for i in n:
		var p := feet + Vector3.UP * lerpf(r, ht - r, float(i) / (n - 1))
		var q := inv * p - c
		var out := Vector3(maxf(absf(q.x) - h.x, 0.0), maxf(absf(q.y) - h.y, 0.0), maxf(absf(q.z) - h.z, 0.0))
		best = maxf(best, r - out.length())
	return best


# ---------------------------------------------------------------- finding doors

static func all(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("door") if tree else []


# The door standing at `at` (a key), if there is one.
static func find(tree: SceneTree, at: Vector3) -> Node:
	var best: Node = null
	var bd := 0.5
	for d in all(tree):
		var dist: float = (d as Node3D).global_position.distance_to(at)
		if dist < bd:
			bd = dist
			best = d
	return best


# The door a player at `chest` can work: the one whose leaf or doorway the crosshair is on (aim_point, if any), or
# else (unless only_aimed) the nearest doorway in reach.
static func pick(tree: SceneTree, chest: Vector3, aim_point = null, aim_collider: Object = null, only_aimed := false) -> Node:
	if aim_collider is Node:
		var n: Node = aim_collider
		while n != null:
			if n.is_in_group("door"):
				return n if (n.middle() as Vector3).distance_to(chest) <= REACH + 0.8 else null
			n = n.get_parent()
	var best: Node = null
	var bd := INF
	for d in all(tree):
		var mid: Vector3 = d.middle()
		var dist := mid.distance_to(chest)
		if aim_point is Vector3 and (aim_point as Vector3).distance_to(mid) < 1.3 and dist <= REACH + 0.8:
			return d
		if not only_aimed and dist <= REACH and dist < bd:
			bd = dist
			best = d
	return best


# Which doors are open (for someone who has just built the map: net_game sends it with the round).
static func open_list(tree: SceneTree) -> Array:
	var out := []
	for d in all(tree):
		if d.open:
			out.append(d.key())
	return out


# Every door as the list says (open if it is in it, shut if not), there at once.
static func apply_list(tree: SceneTree, list: Array) -> void:
	for d in all(tree):
		var o := false
		for k in list:
			if k is Vector3 and (k as Vector3).distance_to(d.key()) < 0.5:
				o = true
		d.set_open(o, true)


# ---------------------------------------------------------------- sounds (made here, the first time one is needed)

static var _sounds := {}


func _play(opening: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _snd == null:
		_snd = AudioStreamPlayer3D.new()
		_snd.bus = Sfx.BUS
		_snd.unit_size = 5.0
		_snd.max_distance = 35.0
		add_child(_snd)
		_snd.position = Vector3(0, 1.2, 0)
	var nm := "%s_%s" % [kind, "swing" if opening else "shut"]
	if not _sounds.has(nm):
		_sounds[nm] = _make_sound(kind, opening)
	_snd.stream = _sounds[nm]
	_snd.pitch_scale = 0.94 + 0.12 * fposmod(key().x * 0.37 + key().z * 0.61, 1.0)   # (each door its own voice)
	_snd.play()


# A wooden door: a dry creak that rises and falls (stick and slip), or a low thud with a rattle of the latch. An iron
# one: a thin squeal of the hinge, or a clang. Its own random numbers, never the game's.
static func _make_sound(k: String, swing: bool) -> AudioStreamWAV:
	var rate := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k) + (1 if swing else 2)
	var secs := (0.75 if k == "wood" else 0.6) if swing else (0.45 if k == "wood" else 0.9)
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var lp := 0.0
	var lp2 := 0.0
	var modes := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
	var freqs := [523.0, 1307.0, 2011.0, 2789.0] if k == "iron" else [96.0, 141.0, 233.0, 310.0]
	for i in n:
		var t := float(i) / rate
		var u := float(i) / n
		var s := 0.0
		if swing:
			# the creak: pulses of a buzzy tone whose pitch wanders (the hinge grabbing and letting go)
			var f := (180.0 if k == "wood" else 900.0) * (1.0 + 0.35 * sin(u * PI * 1.3) + 0.08 * sin(t * 23.0))
			var rate_p := (38.0 if k == "wood" else 60.0) * (1.0 + 0.5 * u)
			ph += f / rate
			var saw := 2.0 * fposmod(ph, 1.0) - 1.0
			var pulse := pow(maxf(0.0, sin(t * rate_p * TAU)), 6.0)
			s = saw * (0.25 + 0.75 * pulse) * (0.5 if k == "wood" else 0.32)
			lp = lerpf(lp, s, 0.35 if k == "wood" else 0.6)
			s = lp
			var env := sin(minf(u / 0.08, 1.0) * PI * 0.5) * pow(1.0 - u, 0.8)
			s *= env
		else:
			# the shut: a knock of noise through a few ringing body modes (wood dull and short, iron long and bright)
			var hit := rng.randf_range(-1.0, 1.0) * exp(-t * (90.0 if k == "wood" else 60.0))
			if k == "wood" and t > 0.09 and t < 0.16:   # (the latch dropping)
				hit += rng.randf_range(-0.4, 0.4) * exp(-(t - 0.09) * 70.0)
			for m in 4:
				var md: Array = modes[m]
				var w := TAU * float(freqs[m]) / rate
				var damp := exp(-(18.0 if k == "wood" else 3.2) * (1.0 + m * 0.6) / rate)
				var y: float = 2.0 * damp * cos(w) * float(md[0]) - damp * damp * float(md[1]) + hit * 0.06
				md[1] = md[0]
				md[0] = y
				s += y * (1.0 if m == 0 else 0.6 / m)
			lp2 = lerpf(lp2, s, 0.5)
			s = lp2 * (2.2 if k == "wood" else 0.9)
			s *= minf(t / 0.002, 1.0)
		data.encode_s16(i * 2, int(clampf(s * 0.6, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
