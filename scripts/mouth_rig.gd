# Mouths (Ted, Dec 6: "Can the Demon mouths slowly open and close when viewed in wardrobe (or just at rest period?)").
# Standing about (in a game or the Wardrobe), a mouth slowly opens, holds, and closes again on an uneven rhythm of its
# own: each body draws its own timings (seeded per body, so a lobby of demons is never in step), with pauses between,
# sometimes a long one, now and then a quick second snap or a small mutter. On the move, in the air, flying or in the
# middle of an action it eases shut. Local and cosmetic: nothing is sent, nothing is rebuilt per frame (a pivot's turn,
# or one uniform on the body's own material copy).
#
# The body says what moves while it is being built, on its Skeleton3D's meta "mouth" (an Array these fill):
#   jaw(sk, pivot, angle)             a Node3D hinge, turned about its own +X by `angle` (radians) times the openness
#                                     (a +X turn drops the chin of anything facing +Z, as every body does at rest)
#   hinge_jaw(sk, mi, hinge, angle)   makes that pivot for a rigid jaw mesh: a MeshInstance3D whose mesh is in model
#                                     space at rest, under any parent (a piece hung on the head bone, tall_kit's K.hang);
#                                     `hinge` in the same model space. Returns the pivot (named "Jaw").
#   kaykit_jaw(sk, att, hinge, angle) the KayKit skulls: their "_Jaw" part (skinned to the head) is unskinned, hung on
#                                     `att` (a BoneAttachment3D on "head") and hinged
#   mouth_material(sk, mat)           a ShaderMaterial given `mouth_open` (0 shut .. 1 its widest) as it changes: the
#                                     body's OWN copy (one shared with other bodies would open all their mouths at once)
# character_rig.gd's setup() adds this node when that meta is there. It reads the rig's own motion (speed, air,
# flying, action) to know "at rest", so it runs wherever the rig does: games, bots, minions, the Wardrobe.
extends Node

const SHUT := 3.0                  # openness a second it closes at when it stops being at rest
const FOLLOW := 7.0                # the most it changes a second at rest (a snap shut is quick, not instant)
const REST_SPEED := 0.4            # m/s: the rig's own line between idle and walking

var mouth := 0.0                   # openness now (0 shut .. 1 its widest): read it, don't set it
var _parts := []                   # the skeleton's "mouth" meta
var _rig: Node
var _rng := RandomNumberGenerator.new()
var _shown := -1.0
var _t := -1.0                     # seconds into the current gape (-1: waiting)
var _wait := 0.0                   # seconds until the next one
var _gape := [1.0, 0.3, 1.0, 1.0]  # its open, hold and close times, and how wide (0..1)
var _more := 0                     # quick follow-ups still to come (a double snap)


# ---------------- what a body registers ----------------

static func _list(sk: Skeleton3D) -> Array:
	if not sk.has_meta("mouth"):
		sk.set_meta("mouth", [])
	return sk.get_meta("mouth")


static func jaw(sk: Skeleton3D, pivot: Node3D, angle: float) -> void:
	_list(sk).append(["jaw", pivot, pivot.basis, angle])


static func mouth_material(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	_list(sk).append(["mat", mat])


static func hinge_jaw(sk: Skeleton3D, mi: MeshInstance3D, hinge: Vector3, angle: float) -> Node3D:
	var parent := mi.get_parent()
	var pivot := Node3D.new()
	pivot.name = "Jaw"
	pivot.transform = mi.transform * Transform3D(Basis.IDENTITY, hinge)
	parent.add_child(pivot)
	parent.remove_child(mi)
	mi.transform = Transform3D(Basis.IDENTITY, -hinge)
	pivot.add_child(mi)
	jaw(sk, pivot, angle)
	return pivot


static func kaykit_jaw(sk: Skeleton3D, att: Node3D, hinge: Vector3, angle: float) -> Node3D:
	var head := sk.find_bone("head")
	for ch in sk.get_children():
		if not (ch is MeshInstance3D and str(ch.name).ends_with("_Jaw")):
			continue
		var mi := ch as MeshInstance3D
		# where the skin put it: its bind pose for the head (mesh space -> the head bone's), else the head's rest
		var bind := sk.get_bone_global_rest(head).affine_inverse()
		if mi.skin != null:
			for i in mi.skin.get_bind_count():
				if mi.skin.get_bind_name(i) == "head" or (mi.skin.get_bind_name(i) == "" and mi.skin.get_bind_bone(i) == head):
					bind = mi.skin.get_bind_pose(i)
		sk.remove_child(mi)
		mi.skin = null
		mi.skeleton = NodePath()
		mi.transform = bind
		att.add_child(mi)
		return hinge_jaw(sk, mi, hinge, angle)
	return null


# ---------------- moving them ----------------

func _init(parts: Array, seed_from: int) -> void:
	_parts = parts
	name = "Mouth"
	_rng.seed = seed_from * 7919 + 17
	_wait = _rng.randf_range(0.6, 4.0)   # (thumbnails, taken a few frames in, show it shut)
	process_priority = 11                # (after the rig has read this frame's motion)


func _ready() -> void:
	_rig = get_parent()


func _at_rest() -> bool:
	if _rig == null:
		return true
	if _rig.get("flying") == true or _num("_air") > 0.2 or _num("_speed") > REST_SPEED:
		return false
	return Time.get_ticks_msec() / 1000.0 >= _num("_action_until")


# (one of the rig's numbers; 0 if it has none by that name)
func _num(key: String) -> float:
	var v = _rig.get(key)
	return float(v) if v is float or v is int else 0.0


# One gape: [open, hold, close, how wide]. Mostly slow and wide (a lazy, hungry yawn of a jaw), sometimes a small
# mutter, sometimes snapped shut.
func _new_gape() -> void:
	var r := _rng.randf()
	if r < 0.2:
		_gape = [_rng.randf_range(0.4, 0.7), _rng.randf_range(0.05, 0.3), _rng.randf_range(0.35, 0.6), _rng.randf_range(0.25, 0.45)]
	else:
		_gape = [_rng.randf_range(0.8, 1.7), _rng.randf_range(0.25, 1.4), _rng.randf_range(0.7, 1.4), _rng.randf_range(0.6, 1.0)]
		if _rng.randf() < 0.25:
			_gape[2] = _rng.randf_range(0.18, 0.3)   # snapped shut
			_more = 1 if _rng.randf() < 0.5 else 0   # ... and a quick second snap
	_t = 0.0


func _shape(t: float) -> float:
	var o: float = _gape[0]
	var h: float = _gape[1]
	var c: float = _gape[2]
	var w: float = _gape[3]
	if t < o:
		return w * smoothstep(0.0, 1.0, t / o)
	if t < o + h:
		return w * (0.93 + 0.07 * sin(PI * 0.5 * (t - o) / h))   # (it keeps easing a touch wider as it holds)
	if t < o + h + c:
		var k := (t - o - h) / c
		return w * (1.0 - (k * k if c < 0.35 else smoothstep(0.0, 1.0, k)))
	return -1.0


func _process(delta: float) -> void:
	var want := 0.0
	if _at_rest():
		if _t < 0.0:
			_wait -= delta
			if _wait <= 0.0:
				_new_gape()
		if _t >= 0.0:
			_t += delta
			var v := _shape(_t)
			if v < 0.0:
				_t = -1.0
				if _more > 0:
					_more -= 1
					_gape = [_rng.randf_range(0.2, 0.3), 0.05, _rng.randf_range(0.15, 0.22), _gape[3] * _rng.randf_range(0.45, 0.65)]
					_t = 0.0
					_wait = 0.0
				else:
					_wait = _rng.randf_range(4.0, 7.0) if _rng.randf() < 0.15 else _rng.randf_range(0.8, 3.0)
			else:
				want = v
		mouth = move_toward(mouth, want, delta * FOLLOW)
	else:
		# shut, and a moment's pause once it stops before the next
		_t = -1.0
		_more = 0
		_wait = maxf(_wait, _rng.randf_range(0.8, 2.2))
		mouth = move_toward(mouth, 0.0, delta * SHUT)
	_apply(mouth)


func _apply(v: float) -> void:
	if absf(v - _shown) < 0.002:
		return
	_shown = v
	for p in _parts:
		if p[0] == "jaw":
			(p[1] as Node3D).basis = (p[2] as Basis) * Basis(Vector3.RIGHT, float(p[3]) * v)
		else:
			(p[1] as ShaderMaterial).set_shader_parameter("mouth_open", v)
