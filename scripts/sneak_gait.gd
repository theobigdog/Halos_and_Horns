# The sneak (Ted, Dec 6: "The sneaking animation looks more like sprinting, based on how the model's legs work, that
# should be slowed down a bit"). The KayKit packs have no sneak, so it was the walk under the crouch (crouch_modifier.gd),
# and a crouched walk's steps are short: to keep up with sneaking speed (2.7 m/s) its legs pedalled at 2.4 to 3.3
# cycles a second, quicker than the run's. This makes "Sneaking" from the walk: the same cycle (so a walk or run
# cross-fades into it in step) with the legs swinging much further, so each step is a long, deliberate reach with the
# knee lifted high, and the arms held in close instead of swinging. character_rig.gd plays it slowly (SNEAK_RATES);
# the feet slide a little at full sneaking speed (no chibi leg reaches far enough for a slow sneak at 2.7 m/s).
#
#   SneakGait.add(player, tall)   adds "Sneaking" to the player's library (made once per source walk, cached; the
#                                 tall body's walk is its own, scripts/tall_rig.gd, so it gets SWING_TALL).
extends RefCounted

const NAME := "Sneaking"
const SOURCE := "Walking_A"
# bone -> how much further it swings about its own average through the cycle (1 = as the walk does). Chibi legs are
# stubby, so they reach much further; the tall body's long legs only a little (more and a crouched step is a lunge).
const SWING := {
	"upperleg.l": 1.9, "upperleg.r": 1.9,   # the long reach
	"lowerleg.l": 1.5, "lowerleg.r": 1.5,   # the knee lifts high through the swing
	"foot.l": 1.3, "foot.r": 1.3,
	"upperarm.l": 0.35, "upperarm.r": 0.35, # arms held in, barely swinging
	"lowerarm.l": 0.5, "lowerarm.r": 0.5,
	"spine": 0.8, "chest": 0.8,
}
const SWING_TALL := {
	"upperleg.l": 1.35, "upperleg.r": 1.35,
	"lowerleg.l": 1.25, "lowerleg.r": 1.25,
	"foot.l": 1.15, "foot.r": 1.15,
	"upperarm.l": 0.35, "upperarm.r": 0.35,
	"lowerarm.l": 0.5, "lowerarm.r": 0.5,
	"spine": 0.8, "chest": 0.8,
}
# the arms' own resting turn while sneaking: elbows bent, hands held up in front (degrees about the bone's local X)
const HOLD := {"lowerarm.l": -38.0, "lowerarm.r": -38.0}
const BOB := 0.7                  # the hips' rise and fall, as a share of the walk's

static var _made := {}            # source animation id -> the sneak made from it


static func add(ap: AnimationPlayer, tall := false) -> void:
	if ap == null or ap.has_animation(NAME) or not ap.has_animation(SOURCE):
		return
	var src := ap.get_animation(SOURCE)
	var key := src.get_instance_id()
	if not _made.has(key):
		_made[key] = make(src, SWING_TALL if tall else SWING)
	var lib := ap.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	if not lib.has_animation(NAME):
		lib.add_animation(NAME, _made[key])


static func make(src: Animation, swing: Dictionary) -> Animation:
	var a: Animation = src.duplicate(true)
	a.loop_mode = Animation.LOOP_LINEAR
	for t in a.get_track_count():
		var bone := str(a.track_get_path(t)).get_slice(":", 1)
		var n := a.track_get_key_count(t)
		if n < 2:
			continue
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and swing.has(bone):
			var k: float = swing[bone]
			var mean := _mean(a, t)
			var hold := Quaternion.IDENTITY
			if HOLD.has(bone):
				hold = Quaternion(Vector3.RIGHT, deg_to_rad(HOLD[bone]))
			for i in n:
				var q: Quaternion = a.track_get_key_value(t, i)
				var d := (mean.inverse() * q).normalized()
				if d.w < 0.0:
					d = -d
				var ang := d.get_angle()
				var out := mean
				if ang > 0.00001:
					out = mean * Quaternion(d.get_axis().normalized(), ang * k)
				a.track_set_key_value(t, i, (out * hold).normalized())
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D and bone == "hips":
			var lo := INF
			for i in n:
				lo = minf(lo, (a.track_get_key_value(t, i) as Vector3).y)
			for i in n:
				var p: Vector3 = a.track_get_key_value(t, i)
				p.y = lo + (p.y - lo) * BOB
				a.track_set_key_value(t, i, p)
	return a


# The average turn of a rotation track (its keys, sign-aligned, summed and normalised: fine for a swing of tens of degrees).
static func _mean(a: Animation, t: int) -> Quaternion:
	var first: Quaternion = a.track_get_key_value(t, 0)
	var sum := Vector4.ZERO
	for i in a.track_get_key_count(t):
		var q: Quaternion = a.track_get_key_value(t, i)
		if q.dot(first) < 0.0:
			q = -q
		sum += Vector4(q.x, q.y, q.z, q.w)
	sum = sum.normalized()
	return Quaternion(sum.x, sum.y, sum.z, sum.w)
