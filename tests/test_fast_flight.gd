# Flying at a run looks another thing than flying (fast_flight.gd): the body lies out with a fist ahead, the wings beat faster, there is more fire; and only then.
#   godot --headless --fixed-fps 60 -s res://tests/test_fast_flight.gd
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Effects = preload("res://scripts/effects.gd")
const FastFlight = preload("res://scripts/fast_flight.gd")
const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


# A second and a half at that speed: [how level the back lies (degrees from upright), how far the right hand is ahead of the chest (body heights),
# beats a second, flames burning, the clip]
func _fly(b, fx: Node3D, src: Node3D, speed: float) -> Array:
	var sk: Skeleton3D = b._sk
	var got := [0.0, 0.0]
	var grab := func() -> void:
		var hips := sk.get_bone_global_pose(sk.find_bone("hips")).origin
		var chest := sk.get_bone_global_pose(sk.find_bone("chest")).origin
		got[0] = rad_to_deg((chest - hips).angle_to(Vector3.UP))
		got[1] = sk.get_bone_global_pose(sk.find_bone("hand.r")).origin.z - chest.z
	sk.skeleton_updated.connect(grab)
	var turns := 0.0
	var was: float = b._wm._phase if b._wm else 0.0
	for i in 90:
		b.global_position += Vector3(0, 0, -speed * DT)
		src.position = b.global_position
		await process_frame
		if b._wm and i >= 30:
			turns += fposmod(b._wm._phase - was, 1.0)
		if b._wm:
			was = b._wm._phase
	sk.skeleton_updated.disconnect(grab)
	var burning: int = fx._flames.filter(func(f): return f[0] < 1.0).size()
	return [got[0], got[1], turns, burning, b.anim.current_animation]


func _run() -> void:
	await process_frame
	check(FastFlight.IN > 6.5 * 1.2 and FastFlight.OUT > 6.5 * 1.1 and FastFlight.IN < 6.5 * 1.6 * 0.9, "a demon flying at its own pace isn't at it, one at a run is")
	for who: String in ["", "SkunkDemon", "Krampus", "TheoDemon"]:
		var b = Bodies.make("demon", {} if who == "" else {"head": who, "upper": who, "lower": who, "crown": Characters.set_crown(who), "skin": "natural", "trail": ""})
		root.add_child(b)
		while b.get("pending") != "":
			await process_frame
		var src := Effects.fly_flames()
		root.add_child(src)
		src.emitting = true
		for i in 3:
			await process_frame
		var fx: Node3D = src.get_meta("fx")
		b.flying = true
		b.global_position = Vector3(0, 5, 0)
		var slow: Array = await _fly(b, fx, src, 6.5)
		var fast: Array = await _fly(b, fx, src, 10.4)
		var name := who if who != "" else "plain demon"
		check(fast[0] > 48.0 and fast[0] > slow[0] + 25.0, "%s lies out along the way (%.0f degrees from upright; %.0f flying slowly)" % [name, fast[0], slow[0]])
		check(fast[1] > slow[1] + 0.5, "...a fist ahead (%.1f in front of the chest; %.1f)" % [fast[1], slow[1]])
		check(b._wm == null or b._wm._wings.is_empty() or fast[2] > slow[2] * 1.4, "...the wings beat faster (%.1f a second; %.1f)" % [fast[2], slow[2]])
		check(fast[3] > slow[3] * 1.3, "...in more fire (%d flames; %d)" % [fast[3], slow[3]])
		var after: Array = await _fly(b, fx, src, 6.5)
		check(after[4] == "Jump_Idle" and after[3] < fast[3] * 0.85, "...and back to flying as ever when it slows down")
		b.flying = false
		await _fly(b, fx, src, 10.4)
		check(b.anim.current_animation != FastFlight.NAME, "...on the ground at that speed it runs (%s)" % b.anim.current_animation)
		b.free()
		src.queue_free()
		await process_frame
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
