# Hound Out of Hell (a demon's skill; Ted, Dec 31: "The demon converts to a hellhound and crawls on all fours for a short duration, gaining a slight speed
# buff briefly and the hit box flattens during this period"): how the body goes on all fours, on every screen. HoundForm.add(player) makes the clip
# "Hound_Run", a low bounding run, out of whoever it is: every skin has it, and looks like itself. character_rig.gd plays it while `hound`, as fast as they go.
# How long, how fast and what it costs is skills.gd's (HOUND_...); what it does to us is player.gd's (hound_left): as low as somebody crouched.
extends RefCounted

const DashPunch = preload("res://scripts/dash_punch.gd")
const FastFlight = preload("res://scripts/fast_flight.gd")
const Sfx = preload("res://scripts/sfx.gd")
const NAME := "Hound_Run"
const LENGTH := 0.5        # s a bound takes...
const AT := 9.0            # ...at this many m/s
const SLOWEST := 0.0       # (standing still it stands still, on all fours)
const FASTEST := 1.7
const HIPS := Vector2(0.72, 0.84)    # (of the skeleton's 2.1)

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
		_made[key] = FastFlight.between(src, found[0], gathered(), stretched(), LENGTH,
				func(_bone: String, time: float) -> float: return 0.5 - 0.5 * cos(TAU * time / LENGTH), HIPS)
	if lib.has_animation(NAME):
		if lib.get_animation(NAME) == _made[key]:
			return
		lib.remove_animation(NAME)
	lib.add_animation(NAME, _made[key])


# What is heard as it starts: the Fear's roar, out of a smaller throat. (`off`: as skill_fx.gd's stands_off.)
static func growl(parent: Node, at: Vector3, off := 1.0) -> void:
	var v := AudioStreamPlayer3D.new()
	Sfx.put(v, Sfx.file("fear_2"))
	v.pitch_scale = 1.55
	v.volume_db = -5.0
	v.unit_size = 7.0 * off
	v.max_distance = 35.0 * off
	parent.add_child(v)
	v.global_position = at + Vector3.UP * 0.5
	v.play()
	v.finished.connect(v.queue_free)


# The feet brought in under it...
static func gathered() -> Dictionary:
	return _on_fours(80.0, 62.0,
			[Vector3(-0.16, -0.9, 0.1), Vector3(-0.04, -0.9, -0.42)], [Vector3(0.18, -0.92, -0.05), Vector3(0.04, -0.86, -0.5)],
			[Vector3(-0.14, -0.42, 0.9), Vector3(-0.02, -0.72, -0.69), Vector3(0.0, -0.3, 0.95)], [Vector3(0.14, -0.56, 0.82), Vector3(0.02, -0.68, -0.73), Vector3(0.0, -0.3, 0.95)])


# ...and flung out before and behind.
static func stretched() -> Dictionary:
	return _on_fours(72.0, 66.0,
			[Vector3(-0.12, -0.72, 0.69), Vector3(-0.02, -0.86, 0.5)], [Vector3(0.12, -0.8, 0.6), Vector3(0.02, -0.92, 0.38)],
			[Vector3(-0.1, -0.5, -0.86), Vector3(0.0, -0.42, -0.9), Vector3(0.0, -0.5, -0.86)], [Vector3(0.1, -0.6, -0.8), Vector3(0.0, -0.46, -0.88), Vector3(0.0, -0.5, -0.86)])


# A pose for dash_punch.gd with the back leaned so far forward, every limb said as it points in the world (+Z ahead).
static func _on_fours(lean: float, head: float, arm_r: Array, arm_l: Array, leg_r: Array, leg_l: Array) -> Dictionary:
	var back := Basis(Vector3.RIGHT, -deg_to_rad(lean))   # (the legs are said from the hips)
	return {"lean": lean, "turn": [0.0, 0.0, 0.0], "head": head,
		"arm.r": ["w", arm_r[0], arm_r[1]], "arm.l": ["w", arm_l[0], arm_l[1]],
		"leg.r": leg_r.map(func(d: Vector3) -> Vector3: return back * d), "leg.l": leg_l.map(func(d: Vector3) -> Vector3: return back * d)}
