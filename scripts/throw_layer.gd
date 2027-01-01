# The arm throws, the legs run on (Dec 26: shooting fast on the run "the legs sometimes look as if they stand still").
# "Throw" is an animation of the whole body, and it was played in place of the run for 0.45 s a throw: with throws up to
# 10 a second the run never came back in between, and the body slid along with its legs planted. So on the move (and in
# the air) character_rig.gd keeps the legs' own animation going, and this lays the throw over it from the hips up: the
# back, the arms and the head go exactly where the throw has them, whichever way the running hips point just then.
# Standing still the whole body throws, as it always did; the two are at the same moment of the throw, so setting off or
# stopping halfway through one shows no seam.
# The first modifier on the skeleton: the crouch, the turned hips and all a skin brings of its own come after it, as they
# do after an animation. What a skin holds (a cane, a harp) asks the AnimationPlayer what is being played: `now()` there.
extends SkeletonModifier3D

const CLIP := "Throw"
const IN := 0.08        # s to come in, and to go again: the blends the whole body has
const OUT := 0.2
# A blessing leaves the hand the moment the button goes down, and the clip lets go 0.68 s in: thrown from its start, all that was ever seen of it in
# 0.45 s was the arm going slowly back (Ted, Dec 31: "can we add animation for the throwing of the blessings?"). So a quick throw starts with the
# arm drawn back already and goes through it faster: the hand whips forward with the blessing, and comes down after. First guesses.
const QUICK := 0.5      # asked for this long or less, it is a quick one
const DRAWN := 0.56     # s into the clip: the arm drawn back
const RATE := 1.7       # ...and how fast from there
const AGAIN := 0.64     # (one right after the other, up to ten a second: not drawn back as far, or the arm is a blur)
const QUICK_IN := 0.05

var anim: AnimationPlayer
var at := 0.0           # s into the throw
var left := 0.0         # s more of it
var share := 0.0        # how much of the throw shows
var over := false       # the legs do something else meanwhile (false: the whole body throws, and this has nothing to do)
var rate := 1.0         # how fast it goes through the clip
var _from := 0.0        # (thrown again before it was over: from where the arm was, s into the clip, back to where it starts...
var _wrap := 1.0        # ...0 to 1)
var _tracks := []       # [bone, its turning track], from the hips' children up; the first ones hang on the hips
var _hips := -1
var _hips_track := -1


# What the upper body plays, for whatever is held in a hand: [name, s into it].
static func now(ap: AnimationPlayer) -> Array:
	if ap.has_meta("over"):
		return ap.get_meta("over")
	return [String(ap.current_animation), ap.current_animation_position if ap.current_animation != "" else 0.0]


func start(seconds: float) -> void:
	var quick := seconds <= QUICK
	if quick or left <= 0.0:
		_from = at
		_wrap = 0.0 if left > 0.0 or share > 0.0 else 1.0
		at = (DRAWN if _wrap >= 1.0 else AGAIN) if quick else 0.0
	rate = RATE if quick else 1.0
	left = seconds


func throwing() -> bool:
	return left > 0.0


# Each frame, before the skeleton is posed (character_rig.gd).
func tick(delta: float) -> void:
	var on := left > 0.0
	left = maxf(left - delta, 0.0)
	if on or share > 0.0:
		at += delta * rate
		var long := anim.get_animation(CLIP).length
		if at > long:
			if on and rate == 1.0:
				_from = long
				_wrap = 0.0
			at = 0.0 if on and rate == 1.0 else long
	_wrap = minf(_wrap + delta / (IN if rate == 1.0 else QUICK_IN), 1.0)
	share = move_toward(share, 1.0 if on else 0.0, delta / ((IN if rate == 1.0 else QUICK_IN) if on else OUT))
	active = over and share > 0.0
	if active and on:
		anim.set_meta("over", [CLIP, at])
	elif anim.has_meta("over"):
		anim.remove_meta("over")


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or anim == null or share <= 0.0:
		return
	var clip := anim.get_animation(CLIP)
	if _hips < 0:
		_find(sk, clip)
		if _hips < 0:
			return
	var w := smoothstep(0.0, 1.0, share)
	# (the back hangs on the hips: turned back by as much as the running hips differ from the throwing ones)
	var hq := sk.get_bone_pose_rotation(_hips)
	var back := hq.inverse() * clip.rotation_track_interpolate(_hips_track, at) if _hips_track >= 0 else Quaternion.IDENTITY
	for t: Array in _tracks:
		var q := clip.rotation_track_interpolate(t[1], at)
		if _wrap < 1.0:
			q = clip.rotation_track_interpolate(t[1], _from).slerp(q, _wrap)
		if t[2]:
			q = back * q
		sk.set_bone_pose_rotation(t[0], sk.get_bone_pose_rotation(t[0]).slerp(q, w).normalized())


func _find(sk: Skeleton3D, clip: Animation) -> void:
	_hips = sk.find_bone("hips")
	if _hips < 0:
		return
	var legs := []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.contains("leg") or n.contains("foot") or n.contains("toe"):
			legs.append(i)
	for t in clip.get_track_count():
		if clip.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var b := sk.find_bone(clip.track_get_path(t).get_concatenated_subnames())
		if b == _hips:
			_hips_track = t
			continue
		if b < 0 or b in legs:
			continue
		var up := sk.get_bone_parent(b)
		while up >= 0 and up != _hips:
			up = sk.get_bone_parent(up)
		if up == _hips:   # (not the root, nor the control bones beside the hips)
			_tracks.append([b, t, sk.get_bone_parent(b) == _hips])
