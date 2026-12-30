# The title screen's angel spreading her wings (open_wings.gd): on every angel there is, the motion starts and ends
# without a jolt, the feet stay put, no hand goes up, and the wings open and fold again; the wings' motion in a game is
# exactly what it was; nothing but the title has it; the title plays it when the demon is found, worked out ahead in
# slivers, and the chase behind goes on as before.
#   godot --headless -s res://tests/test_title_motion.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const OpenWings = preload("res://scripts/open_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const Stage = preload("res://scripts/title_stage.gd")
const Chase = preload("res://scripts/title_chase.gd")
const DT := 1.0 / 60.0
const WATCHED := ["head", "chest", "hand.l", "hand.r", "lowerarm.l", "lowerarm.r", "upperleg.l", "lowerleg.r"]
# (the skeleton's units: a body is 2.35 of them tall)
const SLIDE := 0.016        # a foot's own drift in the plain idle is up to 0.011
const JOLT := 1.0           # degrees a frame that a bone's turn may change by from one frame to the next

var failures := 0
var poses := {}             # body -> its bones as drawn (after the skin's own modifiers: a held staff, a gown)


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func start(b: Node3D) -> void:
	get_root().add_child(b)
	b.set_process(false)
	b.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	b._sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	b._wm._event_in = 1000.0
	b._sk.skeleton_updated.connect(func():
		var p := []
		for i in b._sk.get_bone_count():
			p.append(b._sk.get_bone_global_pose(i))
		poses[b] = p)


func step(b: Node3D, vel := Vector3.ZERO) -> void:
	b.position += vel * DT
	b.anim.advance(DT)
	b._process(DT)
	b._sk.advance(DT)
	b._sk.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


func bone(b: Node3D, n: String) -> Transform3D:
	return poses[b][b._sk.find_bone(n)]


func prepared(b: Node3D) -> void:
	for i in 2000:
		if OpenWings.prepare(b):
			return


# The most a bone's turn a frame has changed by since the last frame (degrees). was, turn: kept from call to call.
func jolted(b: Node3D, was: Dictionary, turn: Dictionary) -> float:
	var most := 0.0
	for n in WATCHED:
		var q := bone(b, n).basis.get_rotation_quaternion()
		if was.has(n):
			var d: Quaternion = q * (was[n] as Quaternion).inverse()
			var v := Vector3(d.x, d.y, d.z) * (2.0 if d.w >= 0.0 else -2.0)
			if turn.has(n):
				most = maxf(most, rad_to_deg(v.distance_to(turn[n])))
			turn[n] = v
		was[n] = q
	return most


func angels() -> Array:
	for v in (Characters as Script).get_script_constant_map().values():
		if v is Script and "force_owned" in v:
			v.force_owned = true
	return Characters.matching_sets("angel").map(func(s): return [s[0], s[1]])


func _run() -> void:
	await _everyone()
	await _same_in_a_game()
	await _only_the_title()
	await _on_the_title()
	print("%d failures" % failures)
	preload("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)


func _everyone() -> void:
	var bad := {"missing": [], "slid": [], "jolted": [], "up": [], "shut": [], "stuck": [], "late": []}
	var all := angels()
	check(all.size() >= 40, "%d angels to look at" % all.size())
	var slivers := 0
	for s in all:
		var b := Bodies.make_now("angel", s[1])
		if b.get("anim") == null:
			bad["missing"].append(s[0])
			continue
		start(b)
		for i in 40 + all.find(s) * 7 % 60:   # (from anywhere in the idle's breath)
			step(b)
		var was := {}
		var turn := {}
		var jolt := 0.0
		var calls := 1
		while not OpenWings.prepare(b) and calls < 2000:   # (as on the title: standing there meanwhile)
			calls += 1
			step(b)
			jolt = maxf(jolt, jolted(b, was, turn))
		slivers = maxi(slivers, calls)
		var feet := [bone(b, "foot.l").origin, bone(b, "foot.r").origin]
		var folded: float = b._wm._pose[WingMotion.P_SWEEP]
		if not OpenWings.play(b):
			bad["missing"].append(s[0])
		var slid := 0.0
		var open := 0.0
		var ended := 0.0
		for f in 330:
			if f == 100:   # (the title was behind another menu for a while: the clock went on, the motion didn't)
				b._action_until = 0.0
			step(b)
			for i in 2:
				slid = maxf(slid, bone(b, ["foot.l", "foot.r"][i]).origin.distance_to(feet[i]))
			jolt = maxf(jolt, jolted(b, was, turn))
			for side in ["l", "r"]:
				if bone(b, "hand." + side).origin.y > bone(b, "upperarm." + side).origin.y and not s[0] in bad["up"]:
					bad["up"].append(s[0])
			open = maxf(open, folded - float(b._wm._pose[WingMotion.P_SWEEP]))
			if ended == 0.0 and b._playing != OpenWings.CLIP:
				ended = f * DT
		if slid > SLIDE:
			bad["slid"].append("%s %.3f" % [s[0], slid])
		if jolt > JOLT:
			bad["jolted"].append("%s %.2f" % [s[0], jolt])
		if open < 0.4:
			bad["shut"].append("%s %.2f" % [s[0], open])
		if b._playing != "Idle" or b._wm.spread != 0.0:
			bad["stuck"].append(s[0])
		if absf(ended - OpenWings.LENGTH) > 0.1:
			bad["late"].append("%s %.2f" % [s[0], ended])
		b.queue_free()
		await process_frame
	check(bad["missing"].is_empty(), "every one of them has it %s" % str(bad["missing"]))
	check(slivers > 10, "worked out over many frames, not in one (%d)" % slivers)
	check(bad["slid"].is_empty(), "their feet stay where they are %s" % str(bad["slid"]))
	check(bad["jolted"].is_empty(), "nothing jolts, at the start, on the way or at the end %s" % str(bad["jolted"]))
	check(bad["up"].is_empty(), "no hand goes above the shoulder %s" % str(bad["up"]))
	check(bad["shut"].is_empty(), "their wings open %s" % str(bad["shut"]))
	check(bad["late"].is_empty(), "it is played to its end, whatever the clock says %s" % str(bad["late"]))
	check(bad["stuck"].is_empty(), "and they stand as before after it, the wings folded %s" % str(bad["stuck"]))


# The same body with and without the title's wings, put through what happens in a game: not a hair's difference.
func _same_in_a_game() -> void:
	var off := {}
	for who in ["TallKnightAmari", "Sara", "SaraAngel", "SnowAngel"]:
		var sets := angels().filter(func(s): return s[1]["head"] == who)
		if sets.is_empty():
			continue
		var pair := [Bodies.make_now("angel", sets[0][1]), Bodies.make_now("angel", sets[0][1])]
		for b in pair:
			start(b)
			b._wm._rng.seed = 7
			b._wm._event_in = 0.4   # (their own fidgets too)
		for f in 700:
			if f == 90:   # (in the middle of one)
				prepared(pair[1])
			var vel := Vector3.ZERO
			if f > 260 and f < 330:
				vel = Vector3(0, 0, -6)       # a run
			elif f >= 330 and f < 350:
				vel = Vector3(0, 5, -6)       # a jump
			elif f >= 350 and f < 380:
				vel = Vector3(0, -6, -6)      # and down
			elif f >= 450 and f < 470:
				vel = Vector3(0, 0, -22)      # a dash
			for b in pair:
				b.crouching = f > 520 and f < 600
				if f == 480:
					b.burst(1.0)
				step(b, vel)
			for i in WingMotion.NP:
				if pair[0]._wm._pose[i] != pair[1]._wm._pose[i]:
					off[who] = f
			for i in pair[0]._wm._wings.size():
				if pair[0]._wm._wings[i]["node"].basis != pair[1]._wm._wings[i]["node"].basis:
					off[who] = f
		check(not pair[0]._wm is OpenWings.Wings and pair[1]._wm is OpenWings.Wings, "%s: one with the title's wings, one without" % who)
		for b in pair:
			b.queue_free()
		await process_frame
	check(off.is_empty(), "standing, fidgeting, running, jumping, dashing, crouched: the same to the last digit %s" % str(off))


func _only_the_title() -> void:
	var b := Bodies.make_now("angel", Characters.default_outfit("angel"))
	start(b)
	check(not b.anim.has_animation(OpenWings.CLIP) and not b._wm is OpenWings.Wings, "a body made for a round has neither the motion nor the wings")
	check(not OpenWings.play(b) and b._playing == "Idle", "...and can't play it")
	b.queue_free()
	var users := []
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "open_wings.gd" and FileAccess.get_file_as_string("res://scripts/" + f).contains("open_wings.gd\")"):
			users.append(f)
	check(users == ["title_chase.gd", "title_stage.gd"], "only the title loads it %s" % str(users))


func _on_the_title() -> void:
	var stage := Stage.new()
	get_root().add_child(stage)
	stage.put_bodies(Bodies.make_now("angel", Characters.default_outfit("angel")), Bodies.make_now("demon", Characters.default_outfit("demon")))
	stage._gag_at = 1.0e9
	for i in 400:
		await process_frame
		if stage.angel.anim.has_animation(OpenWings.CLIP):
			break
	check(stage.angel.anim.has_animation(OpenWings.CLIP), "the standing angel has it long before the demon first hides")
	var hides_as: Node3D = stage._pumpkin
	stage.covered = true
	stage._gag_at = 0.0
	stage._process(DT)
	check(stage._gag_at > stage._t + 2.0 and stage._pumpkin == hides_as, "behind a loading screen the demon doesn't hide, nor right after it")
	stage.covered = false
	stage._gag_at = 0.0
	var hers := []
	var his := []
	for i in 1200:
		await process_frame
		stage._gag_at = maxf(stage._gag_at, 1.0e9)
		if not stage.angel._playing in hers:
			hers.append(stage.angel._playing)
		if not stage.demon._playing in his:
			his.append(stage.demon._playing)
	check(hers == ["Idle", OpenWings.CLIP], "she spreads her wings when he is found, and nothing else %s" % str(hers))
	check(his.any(func(a): return a in ["Taunt", "Interact", "Cheer"]), "he has his own move still %s" % str(his))
	# the chase behind: her wings there too, and the old cheer only with the switch off
	check(Chase.spread_wings, "the chase's angel spreads her wings unless told otherwise")
	for on in [false, true]:
		Chase.spread_wings = on
		var chase := Chase.new()
		stage.add_child(chase)
		chase._next = 0.0
		var did := []
		for i in 3000:
			await process_frame
			if chase._running and chase._pt > 8.9 and chase._pt < 9.6 and not chase.angel._playing in did:
				did.append(chase.angel._playing)
			if chase._pt > 14.0:
				break
		check((OpenWings.CLIP if on else "Cheer") in did and not ("Cheer" if on else OpenWings.CLIP) in did,
				"the chase's angel %s %s" % ["spreads hers" if on else "cheers with the switch off", str(did)])
		if on:   # (the other one goes by the clock)
			check(chase._pt > 14.0 and chase.angel._playing in ["Running_A", "Sprinting", "Walking_A"], "...and runs on after him (%s)" % chase.angel._playing)
		chase.free()
	Chase.spread_wings = true
	stage.queue_free()
	await process_frame
