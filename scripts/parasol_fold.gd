# An umbrella to stand on that folds up with E, and opens again: the beach parasol (beach_pieces.gd) and the big one that hangs in the air
# (lost_pieces.gd). It is a door (door_leaf.gd) whose one leaf is its canopy, open where a door is shut: `open` false, as the map has it, is
# spread and solid; `open` true is furled, and nothing to stand on. So E, the host's word, and the list a late joiner gets all are the doors'.
#
# As soon as it starts to fold its canopy is no longer solid. Whoever stood on it comes down: a body falls by itself, a real prop and
# somebody disguised as one both by main.bump, straight down, in the same words to every screen. Spreading again it pushes nobody:
# it turns solid when it is up and nobody and nothing is in it, as a door that shuts. Its pole and foot are always solid (the piece's Body).
# One that hangs with nothing under it opens again by itself, comes_back seconds after it was folded, or a road of them would stay broken.
extends "res://scripts/door_leaf.gd"

const Kits = preload("res://scripts/prop_kits.gd")
static var Fold: GDScript:   # (not a preload: that reads the whole of it once more, though it is there. Nor a load() as this one is read: prop_kits.gd)
	get: return Kits.of("umbrella_fold")
static var AnimSounds: GDScript:   # (not a preload: that reads the whole of it once more, though it is there)
	get:
		if AnimSounds == null:
			AnimSounds = load("res://scripts/prop_anim_sounds.gd")
		return AnimSounds

const FOLDING := 1.3        # s from spread to furled (first guess)
const ARM := 1.6            # m: E works it from this far, or a little farther if it is aimed at: less than a door's, a beach is full of them (first guess)
const TOUCHES := 0.06       # m over it that still counts as standing on it
const SPREAD := [[0.0, "y_rustle", -14.0], [0.5, "y_fwump", -8.0], [0.86, "y_latch", -12.0]]      # [when, sound (prop_anim_sounds.gd), dB]
const FURLS := [[0.0, "y_latch", -13.0], [0.08, "y_rustle", -10.0], [0.84, "y_strap", -14.0]]

var mesh: MeshInstance3D
var stages := []            # its meshes: [spread, furled, on its way] (umbrella_fold.gd)
var chest_high := 1.2       # m over its foot: what E is measured to
var comes_back := 0.0       # s it stays furled (0: till somebody opens it)
var held := false           # by a lever: it doesn't come back by itself
var _left := 0.0
var _ways := []             # its canopy as two boxes, one turned an eighth: [their middle, half their size]
var _spin := 0.0            # which way its first straight side looks
var _due := []
var _going := false


# canopy: the StaticBody3D of what one stands on, eight-sided, from low to high, r from its middle to each side, the first of them at `spin`.
static func hang(root: Node3D, mi: MeshInstance3D, stages_: Array, canopy: StaticBody3D, low: float, high: float, r: float, spin: float) -> Node3D:
	var f := (load("res://scripts/parasol_fold.gd") as GDScript).new() as Node3D
	f.name = "Fold"
	f.mesh = mi
	f.stages = stages_
	canopy.name = "Canopy"
	f.add_child(canopy)
	f._spin = spin
	f._ways = [Vector3(0, (low + high) * 0.5, 0), Vector3(r, (high - low) * 0.5, r)]
	f.leaves = [[canopy, 0.0, f._ways[0], f._ways[1]]]
	root.add_child(f)
	return f


func swing() -> float:
	return FOLDING


func reach() -> float:
	return ARM


func hint() -> String:
	return "open the umbrella" if open else "close the umbrella"


func middle() -> Vector3:
	return global_transform * Vector3(0, chest_high, 0)


func walled_up() -> bool:
	return false


func toggle() -> void:
	set_open(not open)
	held = false


func set_open(o: bool, snap := false) -> void:   # (by a lever, by a list of the open ones, or as the host says)
	held = o
	_left = comes_back
	super.set_open(o, snap)


func _pose(t: float) -> void:
	if is_instance_valid(mesh):
		Fold.show(mesh, stages, 1.0 - t * t * (3.0 - 2.0 * t))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_moving():
		if _going != open:   # (turned back halfway: the other way's sounds, from there on)
			_says()
		var x := _t if open else 1.0 - _t
		while not _due.is_empty() and x >= float(_due[0][0]):
			_sound(_due.pop_front())
	elif open and comes_back > 0.0 and not held:
		_left -= delta
		if _left <= 0.0:
			_left = comes_back
			_comes_back()


func _comes_back() -> void:
	var main := _main()
	if main != null and main.get("net") != null and main.net.is_host:
		main.net.work_door(self)
	elif main == null or main.is_authority():
		toggle()


static func _main() -> Node:
	return load("res://scripts/power_links.gd")._m()


# ---------------------------------------------------------------- solid, or not

# A piece may be any size: where the canopy is without it, and [its middle, half its size] with it.
func _true_box() -> Array:
	var s := global_basis.get_scale()
	return [Transform3D(global_basis.orthonormalized() * Basis(Vector3.UP, _spin), global_position), _ways[0] * s, _ways[1] * s]


# How far something is into it: into both its boxes (it has eight sides).
func _depth(how: Callable) -> float:
	var b := _true_box()
	var turned := Transform3D((b[0] as Transform3D).basis * Basis(Vector3.UP, PI * 0.25), (b[0] as Transform3D).origin)
	return minf(how.call(b[0], b[1], b[2]), how.call(turned, b[1], b[2]))


func _filled() -> bool:
	if not is_inside_tree():
		return false
	_through.clear()
	for w: Array in _walkers():
		if _depth(func(at: Transform3D, c: Vector3, h: Vector3) -> float: return _press(at, c, h, w)) > -ROOM:
			return true
	for w: Array in _prop_shapes():
		if _depth(func(at: Transform3D, c: Vector3, h: Vector3) -> float: return _into(at, c, h, w[0], w[1])) > GRAZES:
			return true
		if w[2].has_method("force_possess") and w[2].shape_node != null \
				and _depth(func(at: Transform3D, c: Vector3, h: Vector3) -> float: return _into(at, c, h, w[2].shape_node.shape, w[2].shape_node.global_transform)) > -ROOM:
			return true
	return false


func _let_through(_t_: float) -> void:
	var b := _true_box()
	for id: int in _through:
		var n := instance_from_id(id) as Node3D
		if n != null and n.has_method("pass_leaf"):
			n.pass_leaf(leaves[0][0], b[0], b[1], b[2])


# What stood on it falls, real or not. The host, or practice.
func _let_fall() -> void:
	if not is_inside_tree():
		return
	(leaves[0][0] as CollisionObject3D).collision_layer = 0
	var main := _main()
	if main == null or not main.is_authority() or not load("res://scripts/power_links.gd")._in_play(main):
		return
	_look_left = 0
	for w: Array in _prop_shapes():
		if _depth(func(at: Transform3D, c: Vector3, h: Vector3) -> float: return _into(at, c + Vector3.UP * TOUCHES * 0.5, h + Vector3.UP * TOUCHES * 0.5, w[0], w[1])) > 0.0:
			main.bump(w[2], Vector3.ZERO, null)


# ---------------------------------------------------------------- sounds

func _play(begins: bool) -> void:
	if begins:
		_says()
	else:
		while not _due.is_empty():
			_sound(_due.pop_front())


func _says() -> void:
	_going = open
	var x := _t if open else 1.0 - _t
	_due = (FURLS if open else SPREAD).filter(func(e: Array) -> bool: return e[0] >= x - 0.05)


func _sound(e: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer3D.new()
	Sfx.put(p, AnimSounds.get_sound(e[1]))
	p.volume_db = e[2]
	p.pitch_scale = 0.8   # (a big one: lower than the ones in the hand)
	p.unit_size = 5.0
	p.max_distance = 35.0
	p.position = _ways[0]
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
