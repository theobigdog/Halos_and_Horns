# Throwing on the run, the legs keep running (Dec 26: "shooting rapidly while running ... the legs sometimes look as if they
# stand still"). Bodies of every build run along and throw as fast as a player can, posed exactly as on screen; the feet are
# followed frame by frame, beside the same run without throwing.
#   godot --headless --fixed-fps 60 -s res://tests/test_throw_legs.gd          (-- --who=TallMage,... --all --whole)
# Checked: the feet swing as far and as often as without throwing; the throwing hand goes where the throw has it; nothing jumps;
# standing still the whole body throws; a throw begun standing goes on over the first steps.
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const DT := 1.0 / 60.0

var failures := 0
var _sk: Skeleton3D
var _feet := []
var _hand := -1
var _now := {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var all := "--all" in OS.get_cmdline_user_args()
	var who := []
	for role in ["angel", "demon"]:
		who.append(["plain " + role, role, {}])
	var tall: Array = Characters.TALL.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="):
			tall = Array(a.trim_prefix("--who=").split(","))
			all = true
	for i in tall.size():
		if all or i % 9 == 0 or tall[i] in ["Harpist", "Krampus", "ChoirCherub", "LanternGuide", "TheoDemon", "TheoAngel"]:
			var t: String = tall[i]
			who.append([t, load(Characters.TALL[t]).ROLE, {"head": t, "upper": t, "lower": t, "crown": Characters.set_crown(t), "skin": "natural", "trail": ""}])
	for w: Array in who:
		var b = Bodies.make(w[1], w[2])
		root.add_child(b)
		while b.get("pending") != "":
			await process_frame
		_look_at(b)
		if b.anim == null or not b.anim.has_animation("Throw"):
			check(false, "%s can throw at all" % w[0])
			b.free()
			continue
		if "--whole" in OS.get_cmdline_user_args():   # (as it was before: this must fail)
			b._over.free()
			b._over = null
		var worst := 9.0
		var said := []
		for run: Array in [["running", 6.5, Vector3.BACK], ["walking", 3.0, Vector3.BACK], ["strafing", 6.5, Vector3.RIGHT], ["backing up", 6.5, Vector3.FORWARD]]:
			var plain := _go(b, run[1], run[2], 0.0)
			var shot := _go(b, run[1], run[2], 0.1)
			var slow := _go(b, run[1], run[2], 0.42)
			for s: Dictionary in [shot, slow]:
				worst = minf(worst, minf(s["far"] / plain["far"], s["swing"] / plain["swing"]))
			said.append("%s %d%%" % [run[0], roundi(100.0 * minf(shot["swing"] / plain["swing"], slow["swing"] / plain["swing"]))])
			if run[0] == "running":
				# (the Harpist's goes back to her strings before the throw is quite over: 0.42 with the whole body throwing, too)
				check(shot["hand"] < (0.5 if w[0] == "Harpist" else 0.26) and shot["hand"] < plain["hand"] * 0.75 and plain["hand"] > 0.2, "%s: on the run the hand goes where the throw has it (%.2f off; %.2f without a throw)" % [w[0], shot["hand"], plain["hand"]])
				check(shot["jump"] < maxf(plain["jump"] * 1.6, 0.6), "%s: no jump in it (%.2f a frame at the most; %.2f running)" % [w[0], shot["jump"], plain["jump"]])
		check(worst > 0.85, "%s: the feet run on under fast throws (%s of the swing without; least %.0f%%)" % [w[0], ", ".join(said), worst * 100.0])
		if b._over != null:
			_stand(b, w[0])
		b.free()
		await process_frame
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)


func _look_at(b: Node3D) -> void:
	b.set_process(false)
	_sk = b.find_children("*", "Skeleton3D", true, false)[0]
	_sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	b.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_feet = [_sk.find_bone("foot.l"), _sk.find_bone("foot.r")]
	_hand = _sk.find_bone("hand.r")
	if not _sk.skeleton_updated.is_connected(_grab):
		_sk.skeleton_updated.connect(_grab)


func _grab() -> void:   # (what the modifiers did can only be read here)
	_now = {"l": _sk.get_bone_global_pose(_feet[0]).origin, "r": _sk.get_bone_global_pose(_feet[1]).origin, "hand": _sk.get_bone_global_pose(_hand).origin}


func _frame(b: Node3D, step: Vector3) -> void:
	b.global_position += step
	b._process(DT)
	b.anim.advance(DT)
	_sk.advance(DT)
	_sk.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)   # (else it is posed only once this whole frame is over)


func _throw(b: Node3D) -> void:
	b.play_action("Throw", 0.45)


# 3 s that way, throwing every `gap` s (0: not at all): how far the feet reach fore and aft, how far they travel, how far the hand
# is from where the throw has it, and the largest step of any of them.
func _go(b: Node3D, speed: float, way: Vector3, gap: float) -> Dictionary:
	b.global_position = Vector3.ZERO
	b._last = Vector3.ZERO
	b._action_until = 0.0
	if b._over != null:
		b._over.left = 0.0
	for i in 60:
		_frame(b, way * speed * DT)
	var lo := INF
	var hi := -INF
	var swing := 0.0
	var jump := 0.0
	var off := 0.0
	var n := 0
	var was := {}
	var next := 0.0
	for i in 180:
		if gap > 0.0 and i * DT >= next:
			next += gap
			_throw(b)
		_frame(b, way * speed * DT)
		if i > 20:
			var d: float = (_now["l"] - _now["r"]).dot(way)
			lo = minf(lo, d)
			hi = maxf(hi, d)
			for k in ["l", "r"]:
				swing += (_now[k] - was[k]).length()
			for k in ["l", "r", "hand"]:
				jump = maxf(jump, (_now[k] - was[k]).length())
			if i > 40:
				off += (_now["hand"] - _hand_in_throw(b, i)).length()
				n += 1
		was = _now.duplicate()
	return {"far": hi - lo, "swing": swing, "jump": jump, "hand": off / maxi(n, 1)}


# Where the throw itself has the hand: the nearest it gets to it anywhere in the clip, with the chest where it is.
var _path := {}
func _hand_in_throw(b: Node3D, _i: int) -> Vector3:
	var key := b.get_instance_id()
	if not _path.has(key):
		var pts := []
		var clip: Animation = b.anim.get_animation("Throw")
		for k in 60:
			var t := clip.length * k / 59.0
			var g := {}
			for bone in _sk.get_bone_count():
				g[bone] = [_sk.get_bone_rest(bone).basis.get_rotation_quaternion(), _sk.get_bone_rest(bone).origin]
			for tr in clip.get_track_count():
				var bone := _sk.find_bone(clip.track_get_path(tr).get_concatenated_subnames())
				if bone < 0:
					continue
				if clip.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
					g[bone][0] = clip.rotation_track_interpolate(tr, t)
				elif clip.track_get_type(tr) == Animation.TYPE_POSITION_3D:
					g[bone][1] = clip.position_track_interpolate(tr, t)
			var at := Transform3D()
			var c := _hand
			while c >= 0:
				at = Transform3D(Basis(g[c][0]), g[c][1]) * at
				c = _sk.get_bone_parent(c)
			pts.append(at.origin)
		_path[key] = pts
	var best: Vector3 = _path[key][0]
	for p: Vector3 in _path[key]:
		if p.distance_to(_now["hand"]) < best.distance_to(_now["hand"]):
			best = p
	return best


# Standing still the whole body throws; setting off, the arm goes on and the legs go.
func _stand(b: Node3D, who: String) -> void:
	b._action_until = 0.0
	b._over.left = 0.0
	for i in 90:
		_frame(b, Vector3.ZERO)
	_throw(b)
	_frame(b, Vector3.ZERO)
	check(b.anim.current_animation == "Throw" and not b._over.active, "%s: standing still the whole body throws" % who)
	var hand: Vector3 = _now["hand"]
	# (Ted, Dec 31: the throw was hardly to be seen: in its 0.45 s the arm only went slowly back)
	var drawn := hand.z
	var out := drawn
	for i in 8:
		_frame(b, Vector3.ZERO)
		drawn = minf(drawn, _now["hand"].z)
		out = maxf(out, _now["hand"].z)
	check(out - drawn > (0.4 if who == "Harpist" else 0.8), "%s: ...the hand whips forward with the blessing (%.1f ahead of where it was, within %.2f s)" % [who, out - drawn, 9 * DT])
	for i in 60:
		_frame(b, Vector3.ZERO)
	_throw(b)
	hand = _now["hand"]
	var rapid := 0.0
	for i in 60:
		if i % 6 == 5:
			_throw(b)
		_frame(b, Vector3.ZERO)
		rapid = maxf(rapid, hand.distance_to(_now["hand"]))
		hand = _now["hand"]
	check(rapid < 0.6, "%s: ...ten a second, standing: no jump in the arm (%.2f a frame at the most)" % [who, rapid])
	for i in 60:
		_frame(b, Vector3.ZERO)
	_throw(b)
	for i in 8:
		_frame(b, Vector3.ZERO)
	hand = _now["hand"]
	var jump := 0.0
	for i in 20:
		_frame(b, Vector3.BACK * 6.5 * DT)
		jump = maxf(jump, hand.distance_to(_now["hand"]))
		hand = _now["hand"]
	check(b.anim.current_animation != "Throw" and jump < 0.45, "%s: ...and setting off halfway through one the legs go at once (%s; the hand's largest step %.2f)" % [who, b.anim.current_animation, jump])
