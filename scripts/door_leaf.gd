# A door that opens and shuts (Ted, Dec 6 note 9). door_sets.gd builds the walls and hangs their leaves under one of
# these: each leaf is a StaticBody3D standing on its hinge line, with its look and its own box collision, so what you
# bump into is where the leaf is. E toggles it (player.gd: the one you aim at, or the nearest one in reach).
#
# Online the host says open or shut (net_game.gd: c_door -> _host_door -> s_door) and every screen swings its own
# copy toward that, so everyone sees the same door. A door is known by where it stands (`key()`), which comes from
# the map, so it is the same on every screen without numbering anything.
#
# Only a shut door is solid (Dec 26: it loses its hit box as soon as it starts to move, and shutting it has none until it has
# finished closing). So whoever opens one walks, throws and looks through it at once, and it goes through
# whatever is in its way: nobody waits for it, and it pushes nothing about.
#
# Fair play (Dec 24, 26). Nobody is ever shut inside a leaf: one that has swung shut on somebody or something turns solid when
# they are out of it, on every screen by itself. People in their own body, disguises and real props all hold that up by where they
# are, a disguise and the prop it looks like by one measure (`_prop_shapes`), and nothing shows that a shut door isn't solid yet.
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
var solid := true           # can it be bumped into? (never while it is open or moves)
var _solid_since := -100.0  # s, by the PC's clock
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
	_look_left = 0
	_harden(snap)


# (what an umbrella to stand on has otherwise: parasol_fold.gd)
func swing() -> float:
	return SWING


func reach() -> float:
	return REACH


func hint() -> String:   # what E would do to it, for the HUD
	return "shut the door" if open else "open the door"


func is_moving() -> bool:
	return not is_equal_approx(_t, 1.0 if open else 0.0)


func _physics_process(delta: float) -> void:
	var want := 1.0 if open else 0.0
	if is_equal_approx(_t, want):
		if _t != want:
			_t = want
			_pose(_t)
		_was_moving = false
		if not open and not solid:
			_harden()
		return
	if not _was_moving:
		_play(true)
	_was_moving = true
	_t = move_toward(_t, want, delta / swing())
	_pose(_t)
	if is_equal_approx(_t, 0.0):
		_play(false)   # (shut: the thud)
		_look_left = 0   # (and look round afresh: is anybody in it?)


func _pose(t: float) -> void:
	var e := t * t * (3.0 - 2.0 * t)   # (eases in and out)
	for l: Array in leaves:
		var body: Node3D = l[0]
		body.rotation.y = float(l[1]) * e


# ---------------------------------------------------------------- solid, or not

# As it should be now: solid if it is shut, and was so already or has nobody and nothing in it. (`afresh`: whatever it was. Somebody
# who joins has just built it, and it may have been shut on a barrel before that.)
func _harden(afresh := false) -> void:
	var now := not open and is_equal_approx(_t, 0.0) and (solid and not afresh or not _filled())
	if now == solid:
		return
	solid = now
	if solid:
		_solid_since = Time.get_ticks_msec() / 1000.0
		_let_through(0.0)
	else:
		_let_fall()
	for l: Array in leaves:
		(l[0] as CollisionObject3D).collision_layer = 1 if solid else 0


# Is anybody or anything in the leaves as they are now? (Something that only grazes one is as well beside it.)
const GRAZES := 0.03        # m (first guess)
const ROOM := 0.02          # m: and we ourselves have to be this far clear of it, or it would shove us out of its way


func _filled() -> bool:
	if not is_inside_tree():
		return false
	_through.clear()
	var who := _walkers()
	var what := _prop_shapes()
	for l: Array in leaves:
		var at := (l[0] as Node3D).global_transform
		for w: Array in who:
			if _press(at, l[2], l[3], w) > -ROOM:
				return true
		for w: Array in what:
			if _into(at, l[2], l[3], w[0], w[1]) > GRAZES:
				return true
			# (our own body as the engine has it, on our own screen, where it is ours to be shoved)
			if w[2].has_method("force_possess") and w[2].shape_node != null and _into(at, l[2], l[3], w[2].shape_node.shape, w[2].shape_node.global_transform) > -ROOM:
				return true
	return false


# What leant on it comes down, as it does when a prop it leant on is knocked away (knock.gd _settle). The host, or practice.
func _let_fall() -> void:
	if not is_inside_tree():
		return
	var main: Node = load("res://scripts/power_links.gd")._m()
	if main == null or not main.is_authority() or not load("res://scripts/power_links.gd")._in_play(main):
		return
	for n in get_tree().get_nodes_in_group("prop"):
		if n is Node3D and n.has_meta("leans") and _by(n, middle(), 2.5):
			main._settle_props(middle())
			return


# Did it turn solid only a moment ago? A throw that the thrower saw go through may be told to the host that late (net_game.gd).
const THROWN_LATE := 0.5           # s (first guess)

static func just_shut(c: Object) -> bool:
	var n := c as Node
	for i in 3:
		if n == null:
			return false
		if n.is_in_group("door"):
			return Time.get_ticks_msec() / 1000.0 - float(n.get("_solid_since")) < THROWN_LATE
		n = n.get_parent()
	return false


# Everything prop-shaped near that may be in a leaf: [its collision shape, where that is, whose]. A real prop, a disguised
# player on this screen or another's, and a practice bot all have the very same one (PropLib.make_shape), turned as they are
# seen to lie. By their real corners.
# (Which props are near is looked over 10 times a second; where those are, every step.)
const PROPS_NEAR := 4.0
const PROPS_LOOK := 6       # steps
var _near := []
var _look_left := 0


func _prop_shapes() -> Array:
	var here := middle()
	_look_left -= 1
	if _look_left <= 0:
		_look_left = PROPS_LOOK
		_near = get_tree().get_nodes_in_group("prop").filter(func(n: Node) -> bool: return n is Node3D and _by(n, here, PROPS_NEAR + 2.0))
	var out := []
	for n in _near:
		if is_instance_valid(n) and n.is_inside_tree() and n.is_in_group("prop") and _by(n, here, PROPS_NEAR):
			_add_shape(out, n)
	var seen := {}
	for g in ["snow_walker", "demon"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and not seen.has(n) and form_of(n) != "" and _by(n, here, PROPS_NEAR):
				seen[n] = true
				if _counts(n):
					_add_shape(out, n)
	return out


static func _by(n: Node3D, here: Vector3, far: float) -> bool:
	var off := n.global_position - here
	return absf(off.x) <= far and absf(off.y) <= far and absf(off.z) <= far


static func _add_shape(out: Array, n: Node3D) -> void:
	if n.has_method("solid_shape"):   # (a disguised player, here or on another's screen: the prop's own box, as it is drawn)
		out.append(n.solid_shape() + [n])
		return
	for c in n.get_children():
		if c is CollisionShape3D and c.shape != null:
			if not c.disabled:
				out.append([c.shape, c.global_transform, n])
			return


# How far a leaf (its box: centre c, half size h, in the space xf) is into such a shape (a box, or a cylinder): the least it
# would have to move to come clear. <= 0: clear, by about that much.
static func _into(xf: Transform3D, c: Vector3, h: Vector3, shape: Shape3D, at: Transform3D) -> float:
	var mine := xf.basis.orthonormalized()
	var its := at.basis.orthonormalized()
	var mid := xf * c
	var off := at.origin - mid
	var ways := [mine.x, mine.y, mine.z]
	var box := shape is BoxShape3D
	if box:
		ways += [its.x, its.y, its.z]
		for i in 3:
			for j in 3:
				ways.append(mine[i].cross(its[j]))
	else:
		# (a cylinder: along it, and from its middle line to the nearest of the leaf)
		ways.append(its.y)
		var q := mine.inverse() * off
		var near := mid + mine * Vector3(clampf(q.x, -h.x, h.x), clampf(q.y, -h.y, h.y), clampf(q.z, -h.z, h.z))
		var out := at.origin - near
		ways.append(out - its.y * out.dot(its.y))
	var least := INF
	for w: Vector3 in ways:
		if w.length_squared() < 0.0001:
			continue
		var u := w.normalized()
		var reach := h.x * absf(u.dot(mine.x)) + h.y * absf(u.dot(mine.y)) + h.z * absf(u.dot(mine.z))
		if box:
			var e: Vector3 = (shape as BoxShape3D).size * 0.5
			reach += e.x * absf(u.dot(its.x)) + e.y * absf(u.dot(its.y)) + e.z * absf(u.dot(its.z))
		else:
			var up := absf(u.dot(its.y))
			reach += float(shape.get("height")) * 0.5 * up + float(shape.get("radius")) * sqrt(maxf(1.0 - up * up, 0.0))
		least = minf(least, reach - absf(off.dot(u)))
	return least


# Nobody there, as far as anyone can tell: invisible (us, or an angel's copy of them; the host and the other demons know it too), or not told of yet.
static func unseen(n: Object) -> bool:
	if n.get("_has_state") == false or n.get("_vanished") == true or float(n.get("vanish_time") if n.get("vanish_time") != null else 0.0) > 0.0 \
			or float(n.get("unseen_for") if n.get("unseen_for") != null else 0.0) > 0.0:
		return true
	var net = n.get("net")
	return net != null and net.has_method("is_unseen") and net.is_unseen(n)


# Is somebody in it, or in its way? Not if they are invisible (Dec 26): a gate that stopped, or a shut door that isn't solid, said that somebody
# was there. A gate goes on through them, and if they turn up again meanwhile it goes on all the same, to the end of that swing.
var _through := {}          # instance id -> true

func _counts(n: Node3D) -> bool:
	if unseen(n):
		_through[n.get_instance_id()] = true
	return not _through.has(n.get_instance_id())


# ...and doesn't push them about, nor shut them in: they walk out of it, either way (us alone: the others are where their own games say).
func _let_through(t: float) -> void:
	for id: int in _through:
		var n := instance_from_id(id) as Node3D
		if n == null or not n.has_method("pass_leaf"):
			continue
		for l: Array in leaves:
			n.pass_leaf(l[0], _leaf_then(l, t), l[2], l[3])


# Where a leaf is at that point of its swing.
func _leaf_then(l: Array, t: float) -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, float(l[1]) * t * t * (3.0 - 2.0 * t)), (l[0] as Node3D).position)


# Everyone near in a body of their own: [feet, radius, height]. (`disguised`: whoever looks like a prop too: swing_gate.gd)
func _walkers(disguised := false) -> Array:
	var out := []
	var here := global_position
	var seen := {}
	for g in ["snow_walker", "demon"]:
		for n in get_tree().get_nodes_in_group(g):
			if not n is Node3D or seen.has(n) or not (n as Node3D).is_visible_in_tree():
				continue
			seen[n] = true
			var at: Vector3 = (n as Node3D).global_position
			if at.distance_to(here) > 5.0 or (not disguised and form_of(n) != "") or not _counts(n):
				continue
			var d := dims(n)
			out.append([at, d.x, d.y])
	return out


# The prop somebody is disguised as ("": none).
static func form_of(n: Object) -> String:
	for f in ["possessed_type", "form", "prop_type"]:   # (us, somebody else, a practice bot)
		var v = n.get(f)
		if v is String and v != "":
			return v
	return ""


# A body's radius and height: a disguise is the prop's size, a body its role's.
static func dims(n: Object) -> Vector2:
	var form := form_of(n)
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


# Walled up: every leaf, shut, has its middle inside something solid that isn't its own wall. (Two gates of The Undercroft stood against bare
# rock: nobody could see them, and E was offered there all the same. Dec 24.) Such a door isn't offered. Felt out once.
var _walled := -1


func walled_up() -> bool:
	if _walled < 0 and is_inside_tree():
		_walled = 1 if not leaves.is_empty() and leaves.all(_leaf_walled) else 0
	return _walled == 1


func _leaf_walled(l: Array) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = BoxShape3D.new()
	q.shape.size = l[3]   # (half its width, height and thickness)
	q.transform = global_transform * Transform3D(Basis(), (l[0] as Node3D).position) * Transform3D(Basis(), l[2])
	q.collision_mask = 1
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var on: Node = hit["collider"]
		if on is StaticBody3D and not on.is_in_group("prop") and not is_ancestor_of(on) and not on.is_ancestor_of(self):
			return true
	return false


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
				return n if (n.middle() as Vector3).distance_to(chest) <= n.reach() + 0.8 else null
			n = n.get_parent()
	var best: Node = null
	var bd := INF
	for d in all(tree):
		var mid: Vector3 = d.middle()
		var dist := mid.distance_to(chest)
		if dist > d.reach() + 0.8 or d.walled_up():
			continue
		if aim_point is Vector3 and (aim_point as Vector3).distance_to(mid) < 1.3:
			return d
		if not only_aimed and dist <= d.reach() and dist < bd:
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


# ---------------------------------------------------------------- sounds

# What a door says, by its kind: finished files (sfx.gd FILES), played at 0 dB, so how loud one is, is in the file. CREAKS: as it opens, and as
# it shuts (the slam cuts that off, SWING seconds on), as many for the one as for the other. SLAMS: as it has fallen shut.
# A kind with no CREAKS has the one made here (_make_creak). To give it real ones, or a kind other slams: the files, and their names here.
const CREAKS := {
	"wood": [["door_wood_opens_a", "door_wood_opens_b"], ["door_wood_closes_a", "door_wood_closes_b"]],   # (one squeaky door, three takes: Dec 30)
}
const SLAMS := {"wood": ["door_wood_shut"], "iron": ["door_iron_shut"]}

static var _creak: AudioStreamWAV      # (made the first time it is needed)


func _play(opening: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _snd == null:
		_snd = AudioStreamPlayer3D.new()
		_snd.unit_size = 5.0
		_snd.max_distance = 35.0
		add_child(_snd)
		_snd.position = Vector3(0, 1.2, 0)
	Sfx.put(_snd, _voice(opening))
	_snd.pitch_scale = 0.94 + 0.12 * fposmod(key().x * 0.37 + key().z * 0.61, 1.0)   # (each door its own voice)
	_snd.play()


# What it says as it starts to move, and when it has fallen shut. (A gate has its own: swing_gate.gd)
func _voice(moves: bool) -> AudioStream:
	if not moves:
		return Sfx.file(_mine(SLAMS[kind]))
	if CREAKS.has(kind):
		return Sfx.file(_mine(CREAKS[kind][0 if open else 1]))
	if _creak == null:
		_creak = _make_creak()
	return _creak


# Which of several is this door's: by where it stands, as its pitch is, so it is the same one on every screen with nothing sent, for somebody
# who joins late too. (Never by chance, nor by how often it was used: they can't know that.) In whole centimeters: no screen can be a hair off.
func _mine(them: Array) -> String:
	return them[posmod(hash(Vector2i((Vector2(key().x, key().z) * 100.0).round())), them.size())]


# An iron door moving: a thin squeal of the hinge.
static func _make_creak() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.6)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / rate
		var u := float(i) / n
		# pulses of a buzzy tone whose pitch wanders (the hinge grabbing and letting go)
		var f := 900.0 * (1.0 + 0.35 * sin(u * PI * 1.3) + 0.08 * sin(t * 23.0))
		var rate_p := 60.0 * (1.0 + 0.5 * u)
		ph += f / rate
		var saw := 2.0 * fposmod(ph, 1.0) - 1.0
		var pulse := pow(maxf(0.0, sin(t * rate_p * TAU)), 6.0)
		lp = lerpf(lp, saw * (0.25 + 0.75 * pulse) * 0.32, 0.6)
		var env := sin(minf(u / 0.08, 1.0) * PI * 0.5) * pow(1.0 - u, 0.8)
		data.encode_s16(i * 2, int(clampf(lp * env * 0.6, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
