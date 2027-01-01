# Flying at a run (Ted, Dec 31: "Sprint flying animation should be different than just flying. Maybe more fire, and change position almost to superman
# style, or super flappy wings or some combination"): all three. The body lies out along the way it goes, one fist ahead, the legs straight behind;
# the wings beat harder and faster (wing_motion.gd); the fire is longer and there is more of it (effects.gd FlyFlames). Told from how fast they really
# fly, on every screen by itself: nothing is sent.
#   FastFlight.add(player)   the clip "Fly_Fast" (a loop), made from the library's own Jump_Idle with the dash punch's tools, once a library
extends RefCounted

const DashPunch = preload("res://scripts/dash_punch.gd")
const NAME := "Fly_Fast"
const IN := 8.3            # m/s over the ground: a demon flies at 6.5, and at 10.4 running. Faster than this it is fast flight...
const OUT := 7.4           # ...until it is slower than this
const LENGTH := 1.3
const FPS := 20.0
const WINGS := 1.65        # how much faster the wings beat
const REACH := {
	"lean": 64.0, "turn": [4.0, 10.0, 17.0], "head": 54.0,
	"arm.r": ["w", Vector3(-0.06, 0.16, 1.0), Vector3(0.05, 0.1, 1.0)],         # the fist ahead
	"arm.l": ["c", Vector3(0.34, -0.9, -0.2), Vector3(0.1, -0.95, 0.12)],      # the other back along the side
	"leg.r": [Vector3(-0.05, -1.0, -0.08), Vector3(-0.02, -0.98, -0.2), Vector3(0.0, -0.8, -0.6)],
	"leg.l": [Vector3(0.06, -0.98, 0.16), Vector3(0.02, -0.86, -0.5), Vector3(0.0, -0.6, -0.8)],   # one knee a little bent
}
const SWAY := {
	"lean": 68.0, "turn": [-3.0, 4.0, 11.0], "head": 58.0,
	"arm.r": ["w", Vector3(-0.1, 0.1, 1.0), Vector3(0.02, 0.14, 1.0)],
	"arm.l": ["c", Vector3(0.42, -0.88, -0.14), Vector3(0.14, -0.94, 0.16)],
	"leg.r": [Vector3(-0.05, -1.0, 0.02), Vector3(-0.02, -0.93, -0.34), Vector3(0.0, -0.75, -0.66)],
	"leg.l": [Vector3(0.06, -1.0, 0.06), Vector3(0.02, -0.92, -0.38), Vector3(0.0, -0.65, -0.76)],
}

static var _made := {}


static func add(ap: AnimationPlayer) -> void:
	if ap == null or not ap.has_animation(DashPunch.SOURCE):
		return
	var lib := ap.get_animation_library("")
	var found := ap.get_parent().find_children("*", "Skeleton3D", true, false) if ap.get_parent() else []
	if lib == null or found.is_empty():
		return
	var src := ap.get_animation(DashPunch.SOURCE)
	var key := src.get_instance_id()
	if not _made.has(key):
		_made[key] = _make(src, found[0])
	if lib.has_animation(NAME):
		if lib.get_animation(NAME) == _made[key]:
			return
		lib.remove_animation(NAME)
	lib.add_animation(NAME, _made[key])


static func _make(src: Animation, sk: Skeleton3D) -> Animation:
	return between(src, sk, REACH, SWAY, LENGTH, func(_bone: String, time: float) -> float: return 0.5 - 0.5 * cos(TAU * time / LENGTH))


# A loop `length` s long that goes to and fro between two poses (written as the dash punch's are), everything else as `src` begins. `how`(bone, time):
# how far toward the second one (0..1). (The angels' hover has one as well: hover_flap.gd; and the demons' hound: hound_form.gd. `hips`: how high up they
# are in each, in the skeleton's own measure; as `src` has them if not said.)
static func between(src: Animation, sk: Skeleton3D, first: Dictionary, second: Dictionary, length: float, how: Callable, hips := Vector2.ZERO) -> Animation:
	var fly := {}
	for t in src.get_track_count():
		if src.track_get_type(t) == Animation.TYPE_ROTATION_3D and src.track_get_key_count(t) > 0:
			fly[str(src.track_get_path(t)).get_slice(":", 1)] = src.track_get_key_value(t, 0)
	var one := DashPunch._pose(sk, first, fly)
	var two := DashPunch._pose(sk, second, fly)
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	for t in src.get_track_count():
		if src.track_get_key_count(t) == 0:
			continue
		var bone := str(src.track_get_path(t)).get_slice(":", 1)
		var n := a.add_track(src.track_get_type(t))
		a.track_set_path(n, src.track_get_path(t))
		a.track_set_interpolation_type(n, Animation.INTERPOLATION_LINEAR)
		if hips != Vector2.ZERO and bone == "hips" and src.track_get_type(t) == Animation.TYPE_POSITION_3D:
			for i in int(ceil(length * FPS)) + 1:
				var when := minf(i / FPS, length)
				a.track_insert_key(n, when, Vector3(0.0, lerpf(hips.x, hips.y, how.call("hips", when)), 0.0))
			continue
		if src.track_get_type(t) != Animation.TYPE_ROTATION_3D or not one.has(bone):
			a.track_insert_key(n, 0.0, src.track_get_key_value(t, 0))
			continue
		var steps := int(ceil(length * FPS))
		for i in steps + 1:
			var time := minf(i / FPS, length)
			a.track_insert_key(n, time, (one[bone] as Quaternion).slerp(two[bone], how.call(bone, time)).normalized())
	return a
