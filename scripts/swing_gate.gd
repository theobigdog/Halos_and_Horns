# A gate that swings away from whoever pushes against it, either way, and comes back by itself (Dec 23: privacy_gate.gd hangs
# its one leaf under this). A door (door_leaf.gd) with a side to it: `way` is where it is going: 0 shut, 1 open toward its -z,
# -1 toward its +z. E works it too, and a lever, which holds it open till it is thrown back.
#
# Online the host says which way it goes and when it comes back (net_game.gd swing_ask -> swing_set) and every screen swings
# its own toward that. What is sent is where the gate stands and which way: never who or what pushed it.
#
# Fair play. A gate must treat a disguised demon and the prop it looks like the same, or it gives it away:
#   - What stands in its way is found by one measure for both (`_things`): it waits for a real crate just as for a demon who
#     looks like one. (A door waits only for players.)
#   - Nothing at rest opens it, whatever it is or leans on. Somebody walking into it does; so does a prop that is knocked
#     into it, and a disguise that is knocked into it, at the same speed and by the same code (knock.gd, shoved.gd).
#   - Everyone sees other players a moment late (remote_player.gd INTERP_DELAY), but a knocked prop on time: so a gate that a
#     player ran into starts that much later on every screen but their own, or it would stir before a disguise had got there.
#   - It comes back when nothing has stood in its way for a moment, again by that one measure, on the host's clock.
extends "res://scripts/door_leaf.gd"

const LEAF := &"push_leaf"

# (first guesses, all of them)
const OPENING := 0.5        # seconds, shut to open
const CLOSING := 1.3        # ...and back
const HOLD := 2.5           # it stands open this long after the last thing has left its way
const STUCK := 1.2          # something in the way as it opens: it gives up after this long, and goes back
const LEAN := 0.6           # m/s into it before it counts as a push
const NEAR := 1.3           # how far from the leaf (sideways) a pusher's middle may be, for the host
const LATE := 1.4           # ...and this much more: the place it has for them is a little old
const TELL := 0.25          # s between a player's pushes
const SEEN_LATE := 0.1      # s: remote_player.gd INTERP_DELAY, and no guess: the two have to be the same (tests/test_push_gate.gd)

var way := 0
var held := false           # by a lever: it doesn't come back by itself
var _at := 0.0              # where it is: -1 .. 1
var _left := HOLD
var _stuck := 0.0
var _due := []              # the host's: [which way it is to go, in how many seconds, who knows already]


func is_moving() -> bool:
	return not is_equal_approx(_at, float(way))


# (door_leaf.gd: every screen by itself, a lever or a list of the open ones)
func set_open(o: bool, snap := false) -> void:
	held = o
	go(1 if o else 0, snap)


func toggle() -> void:
	worked(middle() + global_basis.z)


func go(w: int, snap := false) -> void:
	_due = []
	way = clampi(w, -1, 1)
	open = way != 0
	if not open:
		held = false
	_left = HOLD
	_stuck = 0.0
	if snap:
		_at = float(way)
		_put_at(_at)


# Which way is away from somebody standing there?
func away_from(at: Vector3) -> int:
	return -1 if (global_transform.affine_inverse() * at).z < 0.0 else 1


# Our own player (`player`), or a prop knocked about here, ran into it: here if this game decides, or else the host is asked.
# (`by_decoy`: not we but our minion. Dec 27: the host looked for us at the gate, and it stayed shut.)
func leaned(at: Vector3, player := true, by_decoy := false) -> void:
	if _decides():
		pushed_from(at, 1 if player else 0)
	else:
		_main().net.on_local_swing(key(), by_decoy)


# Offline, or on the host: somebody (`id`; 0: a knocked prop) at `at` pushed against it. (Coming back, it only goes the way it
# came from.)
func pushed_from(at: Vector3, id := 0) -> void:
	var w := away_from(at)
	if way != 0 or not _due.is_empty() or absf(_at) > 0.05 and signf(_at) != w:
		return
	var main := _main()
	if id == 0 or main == null or main.get("net") == null or not main.net.is_host:
		_say(w)
		return
	if id == 1:
		go(w)
	else:
		main.net.say_swing(key(), w, id)
	_due = [w, SEEN_LATE, id]


# ...and now everyone else.
func _tell() -> void:
	var w: int = _due[0]
	var id: int = _due[2]
	if id == 1:
		_due = []
	else:
		go(w)
	_main().net.say_swing(key(), w, 0, id)


# Offline, or on the host: somebody at `at` pressed E at it.
func worked(at: Vector3) -> void:
	if way != 0:
		_say(0)
		return
	var w := away_from(at)
	if absf(_at) > 0.05:
		w = signi(int(signf(_at)))
	_say(w)


func _say(w: int) -> void:
	go(w)
	var main := _main()
	if main != null and main.get("net") != null and main.net.is_host:
		main.net.say_swing(key(), w)


# Is somebody at `at` near enough to have pushed it? (the host, of a joined player)
func near(at: Vector3) -> bool:
	for l: Array in leaves:
		var q := (l[0] as Node3D).global_transform.affine_inverse() * at - (l[2] as Vector3)
		var h: Vector3 = l[3]
		if Vector2(maxf(absf(q.x) - h.x, 0.0), maxf(absf(q.z) - h.z, 0.0)).length() <= NEAR + LATE and absf(q.y) < h.y + 2.0:
			return true
	return false


static func _main() -> Node:
	return load("res://scripts/power_links.gd")._m()


# Does this game decide? (a gate in no round at all does as it likes: the tests)
func _decides() -> bool:
	var main := _main()
	return main == null or main.is_authority()


func _physics_process(delta: float) -> void:
	if not _due.is_empty():
		_due[1] -= delta
		if _due[1] <= 0.0:
			_tell()
	var want := float(way)
	if is_equal_approx(_at, want):
		_through.clear()
		if _at != want:
			_at = want
			_put_at(_at)
		if _was_moving and way == 0:
			_play(false)
		_was_moving = false
		_stuck = 0.0
		if way != 0 and not held and _decides():
			_left = HOLD if _in_way() else _left - delta
			if _left <= 0.0:
				_say(0)
		return
	var next := move_toward(_at, want, delta / (OPENING if way != 0 else CLOSING))
	if _waits(next):
		_stuck += delta
		if way != 0 and not held and _stuck > STUCK and _decides():
			_say(0)
		return
	_stuck = 0.0
	if not _was_moving:
		_play(true)
	_was_moving = true
	_let_through(next)
	_at = next
	_put_at(_at)


# A real hinge and a real latch (Dec 29): short as it is pushed open, longer on its way back, and the leaf falling to. When they are heard is
# as before, and the same whoever or whatever pushed it.
func _voice(moves: bool) -> AudioStream:
	if not moves:
		return Sfx.file("gate_shut")
	return Sfx.file("gate_open") if way != 0 else Sfx.file("gate_back")


func _put_at(t: float) -> void:
	for l: Array in leaves:
		(l[0] as Node3D).rotation.y = float(l[1]) * _eased(t)


static func _eased(t: float) -> float:
	var a := absf(t)
	return signf(t) * a * a * (3.0 - 2.0 * a)


func _leaf_then(l: Array, t: float) -> Transform3D:
	return _leaf_at(l, t)


func _leaf_at(l: Array, t: float) -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, float(l[1]) * _eased(t)), (l[0] as Node3D).position)


# Would it push further into anything at `t` than it does now?
func _waits(t: float) -> bool:
	if not is_inside_tree():
		return false
	for w: Array in _things():
		for l: Array in leaves:
			var then := _press(_leaf_at(l, t), l[2], l[3], w)
			if then > 0.0 and then > _press(_leaf_at(l, _at), l[2], l[3], w) + 0.0005:
				return true
	return false


# Does anything stand where it will come back through?
func _in_way() -> bool:
	for w: Array in _things():
		for l: Array in leaves:
			for i in 6:
				if _press(_leaf_at(l, _at * (1.0 - i / 5.0)), l[2], l[3], w) > (0.02 if i == 0 else -0.05):
					return true
	return false


# Everything near that it mustn't run into: people, disguises and loose props, all as [its foot, its radius, its height].
func _things() -> Array:
	var out := _walkers(true)
	var here := middle()
	var PropLib = load("res://scripts/prop_library.gd")
	for n: Node in get_tree().get_nodes_in_group("prop"):
		if not n is Node3D or not n.has_meta("prop_type"):
			continue
		var at: Vector3 = (n as Node3D).global_position
		if absf(at.x - here.x) > 4.0 or absf(at.z - here.z) > 4.0 or absf(at.y - here.y) > 4.0:
			continue
		var type := str(n.get_meta("prop_type"))
		if PropLib.TYPES.has(type):
			var up: float = n.get_meta("ground_offset", PropLib.origin_height(type, (n as Node3D).global_basis.orthonormalized()))
			out.append([at + Vector3.DOWN * up, PropLib.half_width(type), PropLib.height(type)])
	return out


# Every one that isn't shut, for somebody who has just built the map: [[its key, which way], ...], and theirs put so.
static func states(tree: SceneTree) -> Array:
	var out := []
	for d in all(tree):
		if d.has_method("pushed_from") and d.way != 0:
			out.append([d.key(), d.way])
	return out


static func put(tree: SceneTree, list: Array) -> void:
	for e in list.slice(0, 1024):
		if e is Array and e.size() == 2 and e[0] is Vector3 and e[1] is int:
			var d = find(tree, e[0])
			if d != null and d.has_method("pushed_from"):
				d.go(e[1], true)
