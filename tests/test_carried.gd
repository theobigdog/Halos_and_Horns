# What a skin carries never jumps (Dec 25: The Griefer's cane "glitches briefly... sudden skipping between the two
# positions he holds his cane": its floor guard swung it aside in one frame, twice in every breath). Everything a tall
# skin holds in a hand is followed frame by frame, in the body's own space, headless:
#   - every one of them through its loops (standing, walking, running): no frame's step may stand out from the ones
#     either side of it;
#   - The Griefer's cane through loops, changes of motion, throws, hits, dashes and jumps, at 60, 30 and 20 frames a
#     second (what another player's copy of him may get): no step over a limit, never into the ground, and a tap now
#     and then that lifts it, sets it down and stays down.
#   godot --headless --fixed-fps 60 -s res://tests/test_carried.gd
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")

const SPEEDS := {"walk": 3.0, "run": 6.5, "sprint": 10.4, "sneak": 2.9, "runthrow": 6.5, "fly": 5.0}
# what he does -> [animation, how long it holds him]
const ACTS := {"throw": ["Throw", 0.45], "runthrow": ["Throw", 0.45], "cheer": ["Cheer", 1.4], "hit": ["Hit_A", 0.62], "interact": ["Interact", 1.4]}

var failures := 0
var _sk: Skeleton3D
var _pts := {}      # name -> [bone, the point in its space]
var _now := {}


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _grab() -> void:   # (what the modifiers did to the arm can only be read here)
	for k in _pts:
		_now[k] = _sk.get_bone_global_pose(_pts[k][0]) * (_pts[k][1] as Vector3)


func _dress(who: String) -> Node3D:
	var role: String = load(Characters.TALL[who]).ROLE
	var b = Bodies.make(role, {"head": who, "upper": who, "lower": who, "crown": Characters.set_crown(who), "skin": "natural", "trail": ""})
	get_root().add_child(b)
	b.set_process(false)
	b.global_position = Vector3.ZERO
	_sk = b.find_children("*", "Skeleton3D", true, false)[0]
	_sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	b.find_children("*", "AnimationPlayer", true, false)[0].callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_pts = {}
	_now = {}
	# the far end of whatever hangs on each hand
	for c in _sk.get_children():
		if c is BoneAttachment3D and String(c.bone_name).begins_with("hand"):
			var far := Vector3.ZERO
			for mi in c.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == null or not mi.visible:
					continue
				var bb: AABB = mi.get_aabb()
				for q in 8:
					var p: Vector3 = mi.transform * bb.get_endpoint(q)
					if p.length() > far.length():
						far = p
			if far.length() > 0.18:   # (a ring or a cuff isn't carried)
				_pts[String(c.bone_name)] = [_sk.find_bone(c.bone_name), far]
	_sk.skeleton_updated.connect(_grab)
	return b


# Goes through `plan` ([what, seconds]); returns name -> [[point, what, time in it], ...].
func _follow(b: Node3D, plan: Array, dt: float) -> Dictionary:
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	var hist := {}
	var p := Vector3.ZERO
	b.global_position = p
	b._last = p
	for st in plan:
		var what: String = st[0]
		var t := 0.0
		var until: float = ACTS[what][1] if ACTS.has(what) else (0.6 if what == "dash" else 0.0)
		b.crouching = what in ["sneak", "crouch"]
		b.flying = what == "fly"
		if what == "dash":
			b.dash_punch(0.4, true)
		elif ACTS.has(what):
			b.play_action(ACTS[what][0], until)
		while t < st[1]:
			b._action_until = INF if t < until else 0.0
			if what == "turn":
				b.rotation.y += 2.5 * dt
			var v: float = SPEEDS.get(what, 0.0)
			if what == "dash" and t < 0.4:
				v = 18.0
			p += -b.global_basis.z.normalized() * v * dt
			p.y = maxf(0.0, 4.0 * t - 5.0 * t * t) if what == "jump" else (minf(t, st[1] - t) * 2.0 if what == "fly" else 0.0)
			b.global_position = p
			ap.advance(dt)
			b._process(dt)
			_sk.advance(dt)
			await process_frame
			t += dt
			for k in _now:
				if not hist.has(k):
					hist[k] = []
				hist[k].append([_now[k], what, t])
	return hist


func _run() -> void:
	var carriers := []
	var jumpy := []
	for who: String in Characters.TALL:
		var b := _dress(who)
		await process_frame
		if not _pts.is_empty():
			carriers.append(who)
			var hist: Dictionary = await _follow(b, [["idle", 2.8], ["walk", 1.5], ["run", 1.3]], 1.0 / 60.0)
			for k in hist:
				var h: Array = hist[k]
				for i in range(3, h.size() - 1):
					if h[i][2] < 0.4:
						continue   # (settling into the loop: a cross-fade)
					var step: float = (h[i][0] - h[i - 1][0]).length()
					var beside := maxf((h[i - 1][0] - h[i - 2][0]).length(), (h[i + 1][0] - h[i][0]).length())
					if step > 0.02 and step > 2.2 * beside:
						jumpy.append("%s %s, %s at %.2f s: %.3f in one frame, %.3f beside it" % [who, k, h[i][1], h[i][2], step, beside])
		b.queue_free()
		await process_frame
	check(carriers.size() >= 5 and "TheoDemon" in carriers, "%d skins carry something: %s" % [carriers.size(), ", ".join(carriers)])
	check(jumpy.is_empty(), "nothing carried skips in a loop %s" % ["\n      ".join(jumpy.slice(0, 12))])
	await _cane()
	print("test_carried: %d failure(s)" % failures)
	(load("res://scripts/bg_tasks.gd")).finish_all()
	quit(1 if failures > 0 else 0)


func _cane() -> void:
	const PLAN := [["idle", 1.2], ["walk", 1.4], ["idle", 0.9], ["run", 1.2], ["idle", 0.7], ["sprint", 1.0], ["sneak", 1.4], ["crouch", 1.2],
			["idle", 0.8], ["turn", 1.0], ["throw", 1.0], ["runthrow", 1.0], ["cheer", 2.0], ["hit", 1.0], ["interact", 1.8], ["jump", 1.0], ["fly", 1.2], ["idle", 0.8]]
	for fps: int in [60, 30, 20]:
		var dt := 1.0 / float(fps)
		var b := _dress("TheoDemon")
		await process_frame
		var hold = _sk.get_node("CaneHold")
		var bi := _sk.find_bone("hand.l")
		var inv := _sk.get_bone_global_rest(bi).affine_inverse()
		_pts = {"foot": [bi, inv * hold.foot], "top": [bi, inv * hold.top]}
		_now = {}
		# standing: he taps it, unhurried, and between taps it stands still on the ground
		var h: Array = (await _follow(b, [["idle", 12.0]], dt))["foot"]
		var ground := INF
		for e in h:
			ground = minf(ground, e[0].y)
		var taps := 0
		var up := false
		var still := 0.0
		var most := 0.0
		for i in range(1, h.size()):
			var high: float = h[i][0].y - ground
			var step: float = (h[i][0] - h[i - 1][0]).length()
			most = maxf(most, step)
			if high > 0.05 and not up:
				up = true
				taps += 1
			elif high < 0.012 and up:
				up = false
			if high < 0.004 and h[i - 1][0].y - ground < 0.004 and h[i][2] > 0.6:
				still = maxf(still, step)
		check(taps == 2 and not up, "%d a second: standing 12 s, he taps the cane %d times and it is down again after" % [fps, taps])
		check(most <= 0.06 * 60.0 / fps, "%d a second: the tap is a movement, not a jump (biggest step %.3f)" % [fps, most])
		check(still <= 0.012 * 60.0 / fps, "%d a second: between taps it stands still (biggest step on the ground %.3f)" % [fps, still])
		check(ground > -0.002, "%d a second: standing, its foot never goes into the ground (%.3f)" % [fps, ground])
		# everything else, one after another
		var worst := {}
		var low := INF
		for what in [PLAN]:
			var hist: Dictionary = await _follow(b, what, dt)
			for k in hist:
				var l: Array = hist[k]
				for i in range(1, l.size()):
					worst[l[i][1]] = maxf(worst.get(l[i][1], 0.0), (l[i][0] - l[i - 1][0]).length())
					if k == "foot" and not l[i][1] in ["jump", "fly", "dash"]:
						low = minf(low, l[i][0].y)
		var over := []
		for w in worst:
			if worst[w] > (0.17 if w == "cheer" else 0.15 if w in ["sneak", "idle"] else 0.13) * 60.0 / fps:   # (down into a crouch and up again is 0.07 s since Dec 31, the cane with him; first guesses; a jump of the old kind was three times its neighbours)
				over.append("%s %.3f" % [w, worst[w]])
		check(over.is_empty(), "%d a second: no jump in any motion or change of motion (biggest %.3f) %s" % [fps, worst.values().max(), over])
		check(low > -0.002, "%d a second: never into the ground (%.3f)" % [fps, low])
		b.queue_free()
		await process_frame
