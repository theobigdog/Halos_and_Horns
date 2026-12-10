# The tall body (Ted, Dec 6: new skins are "taller, stylized", not chibi). The same 41-bone KayKit rig the chibi
# characters use, with longer legs, torso and arms and room for a smaller head, so every animation the game
# plays (idle, walk, run, jump, throw, cheer...) and the crouch still work.
#
# Why that's enough: the KayKit animations rotate every bone but only move a few (root, hips, the shoulder and
# hip joints, the hand slots, and IK helpers nothing is skinned to). Every other bone's length comes from its
# rest pose, so lengthening the rests lengthens the limbs, and the few moved bones get their tracks shifted to
# the new rests (the hips' bob and sway grow with the legs).
#
#   TallRig.apply(base)   base: an instanced KayKit character (its Skeleton3D and AnimationPlayer); reshapes
#                         its skeleton and gives its player the tall copy of every animation (made once, cached).
# Model space stays KayKit's (feet at 0, +Z front); the figure is TOP units tall, like Characters.MODEL_HEIGHT,
# so Characters.build's scaling puts it at the same 1.7 m as everyone else (same hitbox, same gameplay), and then
# Characters.TALL_SIZE draws it a little bigger (looks only).
extends RefCounted

# bone -> how its rest position (the offset from its parent: the parent's length) changes. A float scales it;
# a Vector3 scales each axis.
const SHAPE := {
	"spine": 1.04,                        # hips -> chest
	"chest": 1.12,                        # chest -> neck
	"head": 0.97,                         # the neck
	"upperarm.l": Vector3(1.2, 1.0, 1.0), "upperarm.r": Vector3(1.2, 1.0, 1.0),   # a little broader in the shoulder
	"lowerarm.l": 1.55, "lowerarm.r": 1.55,     # upper arm length
	"wrist.l": 1.35, "wrist.r": 1.35,           # forearm
	"hand.l": 1.3, "hand.r": 1.3, "handslot.l": 1.3, "handslot.r": 1.3,
	"upperleg.l": Vector3(0.85, 1.0, 1.0), "upperleg.r": Vector3(0.85, 1.0, 1.0),  # hip joints a little closer
	"lowerleg.l": 2.5, "lowerleg.r": 2.5,       # thigh (KayKit's is the longer of the two by far)
	"foot.l": 3.15, "foot.r": 3.15,             # shin
	"toes.l": 1.2, "toes.r": 1.2,               # foot length (more and the ball of the foot sinks below the floor)
}
const LEGS := 2.77                # how much longer the legs are overall: the hips bob and sway that much more
# ...except the walk and run's rise above their lowest point (see _tall_library)
const BOB_GAITS := {"Walking_A": 2.1}   # (the run is made for the tall legs: scripts/run_gait.gd)
const RunGait = preload("res://scripts/run_gait.gd")
# KayKit's arms hang out wide (fine on stubby chibi arms, a scarecrow on long ones): every animation's upper arms
# are turned this far in toward the body, about the chest's forward axis.
const ARM_IN := 24.0
# Standing about, more again (Ted, Dec 6 night: "the wide arm-stance of the angel looks odd too, that can tone down a
# little"): the idles' arms come this much further in, and this far forward (degrees about the chest's side axis), so
# the hands hang beside the thighs, just in front of a coat or skirt's flare, instead of out past it.
const IDLE_IN := {"Idle": Vector2(9.0, 7.0), "Unarmed_Idle": Vector2(9.0, 7.0)}
# ...and the knees (Ted, Dec 10, T18: "leg clipping that pops through their outfits in front, as they perform their idle
# activity"). KayKit's idle breathes by bending both knees and sinking the hips; on the tall legs (that sink x LEGS) the
# knees came about 10 cm forward at the bottom of every breath, out through every skirt, robe, coat and tabard front.
# The tall idles keep their pose at the top of the breath (where the Wardrobe's pictures are taken) and only this share
# of the bend from there; the hips sink only as far as those legs shorten, so the feet stay planted (_soften_idle).
# At 0.3 the hips sink about 1 cm a breath (was 5) and no gown, robe or tabard is pierced; the coats on krampus.gd's
# CoatPanels still let the outside of the left knee 1.5-3 cm past the panel at the bottom of the breath.
const IDLE_BEND := {"Idle": 0.3, "Unarmed_Idle": 0.3}
const IDLE_LEGS := ["upperleg.l", "lowerleg.l", "foot.l", "upperleg.r", "lowerleg.r", "foot.r"]
static var soften_idle := true    # (preview tools turn it off to show the old idle; set before the first body is built)
const TOP := 2.35                 # model height with the head (KayKit units)
const HEAD := 0.43                # room left for a head, neck base to crown (chibi heads are about 1.0)

# The women's shoulders (Ted, Dec 7: "Female shoulders are still too wide"): their shoulder joints sit this much closer
# in (model units, each side). Every piece is still built on the shared rests (tall_kit.gd's K.at, F.JOINT); the
# skin binds them there (tall_kit.gd put: "tall_narrow"), so at rest the arms and everything skinned to them come in
# by this much and the shoulder blends follow their weights. Their own animation copy keeps the joints there.
const WOMAN_IN := 0.034

static var _libraries := {}       # narrow -> the tall animations for joints that far in
static var _hips_lift := 0.0


static func _skeleton(base: Node) -> Skeleton3D:
	return base.find_children("*", "Skeleton3D", true, false)[0]


# How far the hips rise: the extra thigh and shin length (measured once from the KayKit rests).
static func _lift(sk: Skeleton3D) -> float:
	var extra := 0.0
	for b in ["lowerleg.l", "foot.l"]:
		var i := sk.find_bone(b)
		extra += sk.get_bone_rest(i).origin.length() * (float(SHAPE[b]) - 1.0)
	return extra


static func _shaped(name: String, o: Vector3) -> Vector3:
	if not SHAPE.has(name):
		return o
	var s = SHAPE[name]
	return o * s if s is Vector3 else o * float(s)


static func apply(base: Node, narrow := 0.0) -> void:
	var sk := _skeleton(base)
	var lift := _lift(sk)
	_hips_lift = lift
	var old := {}
	for i in sk.get_bone_count():
		old[sk.get_bone_name(i)] = sk.get_bone_rest(i).origin
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		var r := sk.get_bone_rest(i)
		if n == "hips":
			r.origin += Vector3.UP * lift
		else:
			r.origin = _shaped(n, r.origin)
		sk.set_bone_rest(i, r)
	if narrow != 0.0:
		_narrow(sk, narrow)
	sk.reset_bone_poses()
	var players := base.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var ap: AnimationPlayer = players[0]
	if not _libraries.has(narrow):
		_libraries[narrow] = _tall_library(ap, sk, old)
	for lib in ap.get_animation_library_list():
		ap.remove_animation_library(lib)
	ap.add_animation_library("", _libraries[narrow])


# Brings both shoulder joints `by` closer to her middle (model space), and says so for the skin (tall_kit.gd put).
static func _narrow(sk: Skeleton3D, by: float) -> void:
	for side in [1.0, -1.0]:
		var i := sk.find_bone("upperarm.l" if side > 0.0 else "upperarm.r")
		var parent := sk.get_bone_parent(i)
		var pb := sk.get_bone_global_rest(parent).basis if parent >= 0 else Basis()
		var r := sk.get_bone_rest(i)
		r.origin += pb.inverse() * Vector3(-by * side, 0.0, 0.0)
		sk.set_bone_rest(i, r)
	sk.set_meta("tall_narrow", by)


# The rest-pose shift a bone has from _narrow (zero for those not on an arm).
static func narrow_shift(sk: Skeleton3D, bone: int) -> Vector3:
	if not sk.has_meta("tall_narrow"):
		return Vector3.ZERO
	var by: float = sk.get_meta("tall_narrow")
	var i := bone
	while i >= 0:
		var n := sk.get_bone_name(i)
		if n == "upperarm.l":
			return Vector3(-by, 0.0, 0.0)
		if n == "upperarm.r":
			return Vector3(by, 0.0, 0.0)
		i = sk.get_bone_parent(i)
	return Vector3.ZERO


static func _tall_library(ap: AnimationPlayer, sk: Skeleton3D, old: Dictionary) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var names := Array(ap.get_animation_list())
	names.append(RunGait.SPRINT)
	for name in names:
		if name == "Sneaking":
			continue   # (made from the walk per body kind, scripts/sneak_gait.gd: the tall one from the tall walk)
		# (the run and sprint are the tall body's own, made for these legs: scripts/run_gait.gd; already in tall units,
		# so only their arms get the turn-in below)
		var made: bool = RunGait.SPECS.has(name)
		var a: Animation = RunGait.make(name, ap.get_animation("Running_A"), sk) if made else ap.get_animation(name).duplicate(true)
		for t in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				var arm := str(a.track_get_path(t)).get_slice(":", 1)
				if arm in ["upperarm.l", "upperarm.r"]:
					var side := 1.0 if arm.ends_with(".l") else -1.0   # (+X is the character's left)
					var chest_b := sk.get_bone_global_rest(sk.find_bone("chest")).basis.inverse()
					var fwd := chest_b * Vector3.BACK
					var idle: Vector2 = IDLE_IN.get(name, Vector2.ZERO)
					var tuck := Quaternion(fwd.normalized(), -side * deg_to_rad(ARM_IN + idle.x))
					if idle.y != 0.0:   # (about her left-pointing axis, negative swings the hand forward: KayKit faces +Z)
						tuck = Quaternion((chest_b * Vector3.RIGHT).normalized(), -deg_to_rad(idle.y)) * tuck
					for key in a.track_get_key_count(t):
						a.track_set_key_value(t, key, tuck * (a.track_get_key_value(t, key) as Quaternion))
				continue
			if made or a.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			var bone := str(a.track_get_path(t)).get_slice(":", 1)
			var i := sk.find_bone(bone)
			if i < 0 or bone == "root" or not old.has(bone):
				continue
			var was: Vector3 = old[bone]
			var now := sk.get_bone_rest(i).origin
			var k := LEGS if bone == "hips" else 1.0
			# (Ted, Dec 6: the wings "bounce up and down while she runs": at LEGS the chest bobbed 24 cm a running
			# stride. In the gaits the hips keep their lowest point, where the feet plant, and rise only BOB as far.)
			var low := INF
			if bone == "hips" and name in BOB_GAITS:
				for key in a.track_get_key_count(t):
					low = minf(low, ((a.track_get_key_value(t, key) as Vector3) - was).y)
			for key in a.track_get_key_count(t):
				var v: Vector3 = a.track_get_key_value(t, key)
				var d := (v - was) * k
				if low < INF:
					d.y = low * k + ((v - was).y - low) * float(BOB_GAITS[name])
				a.track_set_key_value(t, key, now + d)
		if soften_idle and IDLE_BEND.has(name):
			_soften_idle(a, sk, IDLE_BEND[name])
		lib.add_animation(name, a)
	return lib


# The idle's legs keep `keep` of their bend from the clip's first pose (the top of the breath), and the hips' sink is
# worked out again from those legs so both feet stay where the clip put them. The leg and hips tracks are resampled
# evenly (their keys don't line up). Measured on the skeleton's rests, so call with the tall rests in place.
static func _soften_idle(a: Animation, sk: Skeleton3D, keep: float) -> void:
	var rot := {}
	var hips_t := -1
	var tracks := {}   # bone -> [rotation track, position track] (-1: none)
	for t in a.get_track_count():
		var bone := str(a.track_get_path(t)).get_slice(":", 1)
		var ty := a.track_get_type(t)
		if ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D:
			continue
		if not tracks.has(bone):
			tracks[bone] = [-1, -1]
		tracks[bone][0 if ty == Animation.TYPE_ROTATION_3D else 1] = t
		if ty == Animation.TYPE_ROTATION_3D and bone in IDLE_LEGS and a.track_get_key_count(t) > 1:
			rot[bone] = t
		elif ty == Animation.TYPE_POSITION_3D and bone == "hips":
			hips_t = t
	if rot.is_empty() or hips_t < 0:
		return
	var hips := sk.find_bone("hips")
	var n := 32
	var times: Array[float] = []
	for i in n + 1:
		times.append(a.length * i / float(n))
	var top := {}
	for bone in rot:
		top[bone] = a.rotation_track_interpolate(rot[bone], 0.0)
	var new_rot := {}
	for bone in rot:
		new_rot[bone] = []
	var new_hips: Array[Vector3] = []
	for time in times:
		var soft := {}
		for bone in rot:
			soft[bone] = (top[bone] as Quaternion).slerp(a.rotation_track_interpolate(rot[bone], time), keep)
			new_rot[bone].append(soft[bone])
		# the feet's height in the clip's own pose and with the softer legs; the hips move (in their parent's
		# space) by the difference, so the feet come back to where the clip put them
		var hp: Vector3 = a.position_track_interpolate(hips_t, time)
		var was := 0.0
		var now := 0.0
		for foot in ["foot.l", "foot.r"]:
			was += _posed(sk, a, tracks, {}, sk.find_bone(foot), time).origin.y * 0.5
			now += _posed(sk, a, tracks, soft, sk.find_bone(foot), time).origin.y * 0.5
		var parent := sk.get_bone_parent(hips)
		var pb := _posed(sk, a, tracks, {}, parent, time).basis if parent >= 0 else Basis()
		new_hips.append(hp + pb.inverse() * Vector3(0.0, was - now, 0.0))
	for bone in rot:
		var t: int = rot[bone]
		while a.track_get_key_count(t) > 0:
			a.track_remove_key(t, 0)
		for i in times.size():
			a.rotation_track_insert_key(t, times[i], new_rot[bone][i])
	while a.track_get_key_count(hips_t) > 0:
		a.track_remove_key(hips_t, 0)
	for i in times.size():
		a.position_track_insert_key(hips_t, times[i], new_hips[i])


# A bone's model-space transform at `time` in clip `a` (rests where it has no track; `swap` overrides rotations).
static func _posed(sk: Skeleton3D, a: Animation, tracks: Dictionary, swap: Dictionary, bone: int, time: float) -> Transform3D:
	var xf := Transform3D()
	var i := bone
	while i >= 0:
		var name := sk.get_bone_name(i)
		var r := sk.get_bone_rest(i)
		var tr: Array = tracks.get(name, [-1, -1])
		var b := r.basis
		if swap.has(name):
			b = Basis(swap[name] as Quaternion)
		elif tr[0] >= 0:
			b = Basis(a.rotation_track_interpolate(tr[0], time))
		var o := a.position_track_interpolate(tr[1], time) if tr[1] >= 0 else r.origin
		xf = Transform3D(b, o) * xf
		i = sk.get_bone_parent(i)
	return xf


# The tall body's crouch (crouch_modifier.gd's numbers are for chibi legs): shallower, the joints bent this share of
# the chibi crouch, and the hips sink as far as the bent legs actually shorten (thigh 0.567, shin 0.463 here: at
# 0.65 of the bend, 40 and 62 degrees, about 0.16), so the feet stay on the floor.
const CROUCH_BEND := 0.65
const CROUCH_DROP := 0.16


static func crouch(m: Node, body: Script = null) -> void:
	m.bend = CROUCH_BEND
	m.hip_drop = CROUCH_DROP
	# A body script may bring its own: const CROUCH := {"bends": {bone: [axis, degrees]}, "drop": hips' sink}
	# (the floor-length gown's is a sinking curtsey: a knee thrust forward goes straight through the skirt).
	if body != null and body.get_script_constant_map().has("CROUCH"):
		var c: Dictionary = body.get_script_constant_map()["CROUCH"]
		m.bends = c["bends"]
		m.bend = 1.0
		m.hip_drop = c["drop"]


# Where things are at rest (model space), for whatever gets built on the tall body.
static func rest_points(sk: Skeleton3D) -> Dictionary:
	var out := {}
	for i in sk.get_bone_count():
		out[sk.get_bone_name(i)] = sk.get_bone_global_rest(i).origin
	return out
