# E on what stays as it was left (Dec 25: a pumpkin's light came late, and hammering E should make it
# flicker): it shows within a frame or two, fast presses all count, and every screen ends up the same as the presser's.
#   godot --headless -s res://tests/test_quick_presses.gd [-- --port=47865]
extends "res://tests/test_seen_online.gd"

const PropAnims = preload("res://scripts/prop_anims.gd")
const PUMPKIN := "halloween/pumpkin_orange_jackolantern"
const GRIN := "jack_o_lantern_grin"
const EVERY := 0.125      # s between two presses: about 8 a second


# As much of a player as a guest's net_game.gd asks for when E is pressed there.
class Presser extends Me:
	var possessed_type := ""
	var anim_presses := 0
	var visual_root := Node3D.new()
	func _init() -> void:
		add_child(visual_root)
	func become(form: String) -> void:
		possessed_type = form
		anim_presses = 0
		for c in visual_root.get_children():
			c.free()
		visual_root.add_child(PropLib.make_visual(form))
	func press() -> int:      # (as player.try_animate: on their own screen at once)
		anim_presses += 1
		PropAnims.press(visual_root.get_child(-1), possessed_type, anim_presses)
		return anim_presses


func _initialize() -> void:
	port = 47865
	super()


# Is it alight, going by what is drawn?
func lit(v: Node) -> bool:
	if not is_instance_valid(v):
		return false
	var a := v.get_node_or_null("PropAnim")
	if a == null:
		return false
	var on := []
	for l in a._p.get("lights", []):
		on.append(l != null and l.is_visible_in_tree())
	for f in a._p.get("flames", []):
		on.append(f.visible)
	if a._p.get("face") != null:
		on.append(float(a._p["face"].get_instance_shader_parameter("lit")) > 0.5)
	return not on.is_empty() and on.all(func(b): return b)


func dark(v: Node) -> bool:
	return is_instance_valid(v) and v.get_node_or_null("PropAnim") != null and not lit(v)


func is_as(v: Node, on: bool) -> bool:
	return lit(v) if on else dark(v)


func _run() -> void:
	await _alone()
	await _every_kind()
	await _online()
	print("\n%s: %d passed, %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", passes, failures])
	for g in guests:
		g.net.leave()
	quit(1 if failures > 0 else 0)


# In Practice, with the player's own key press.
func _alone() -> void:
	main.role = "demon"
	main.start_practice()
	await pause(0.3)
	var p = main.player
	for form: String in [PUMPKIN, GRIN, "dungeon/candle", "lamp", "furniture/lamp_table"]:
		p.force_possess(form)
		await pause(0.6)
		var v: Node = p._prop_visual()
		if form == "lamp":   # (the old lamp: only its shade glows)
			check(p.try_animate() and v.get_node("PropAnim")._p["shade_mat"].emission_enabled, "%s: on with the press" % form)
			continue
		var took := []
		var shown := 0
		var refused := 0
		for i in 10:
			var on := i % 2 == 0
			var at := Time.get_ticks_msec()
			var f := Engine.get_process_frames()
			refused += int(not p.try_animate())
			while not is_as(v, on) and Engine.get_process_frames() - f < 5:
				await process_frame
			took.append(Engine.get_process_frames() - f)
			shown += int(is_as(v, on))
			# (with --fixed-fps the game's own time stands almost still while a full PC draws: 0.125 s can be two frames there, less than the pause between two presses)
			while Time.get_ticks_msec() - at < EVERY * 1000.0 or p._anim_cd > 0.0:
				await process_frame
		check(shown == 10 and took.max() <= 1 and p.anim_presses == 10, "%s, alone: ten presses at 8 a second, %d of them shown (%d refused), frames from press to light %s" % [form, shown, refused, took])
	# (the key's own way, player._unhandled_input, goes straight here; without a window there is no mouse to hold it with)
	p.force_possess(PUMPKIN)
	await pause(0.6)
	var work := 0
	for i in 20:
		p._anim_cd = 0.0
		var t := Time.get_ticks_usec()
		p.try_door()
		p.try_animate()
		work = maxi(work, Time.get_ticks_usec() - t)
	check(work < 4000, "the work done on a press: %.1f ms at most" % (work / 1000.0))
	# the tricks that take a moment still do
	p.force_possess("rocking_chair")
	await pause(0.6)
	check(p.try_animate() and not p.try_animate(), "a trick (the rocking chair) isn't started twice at once")
	for i in 6:
		await physics_frame
	check(not p.try_animate(), "...nor 0.1 s later")
	p.unpossess()


# Everything that stays as it was left: hammered, it ends up just as after one press, or as after none.
func _every_kind() -> void:
	var kinds := {}
	for t: String in PropAnims.TABLE:
		if PropAnims.has_state(t) and PropLib.TYPES.has(t) and not kinds.has(PropAnims.kind(t)):
			kinds[PropAnims.kind(t)] = t
	var ones := []
	for k: String in kinds:
		for n in [7, 8]:
			ones.append([k, n, _hammered(kinds[k]), _hammered(kinds[k])])
	var most: int = 8
	for i in most:
		for o: Array in ones:
			if i < o[1]:
				PropAnims.press(o[2], kinds[o[0]], i + 1)
		await pause(0.06)
	for o: Array in ones:   # (the other one: pressed once, or twice with all the time in the world)
		PropAnims.press(o[3], kinds[o[0]], 1)
	await pause(1.8)
	for o: Array in ones:
		if o[1] == 8:
			PropAnims.press(o[3], kinds[o[0]], 2)
	await pause(1.8)
	for k: String in kinds:
		var bad := []
		for o: Array in ones:
			if o[0] == k and not _settled_alike(k, o[2], o[3]):
				bad.append("%d presses" % o[1])
		check(bad.is_empty(), "%s (%s): hammered, it ends up as after pressing calmly%s" % [k, kinds[k], "" if bad.is_empty() else ": NOT after " + ", ".join(bad)])
	for o: Array in ones:
		o[2].queue_free()
		o[3].queue_free()


func _hammered(t: String) -> Node3D:
	var v := PropLib.make_visual(t)
	root.add_child(v)
	return v


# (what is thrown about by chance lies a little differently every time: then as many parts showing, and home again when tidy)
func _settled_alike(kind: String, a: Node, b: Node) -> bool:
	var la := looks(a)
	var lb := looks(b)
	if kind in ["spill", "disarray", "swarm", "picture", "disco", "mixer"]:
		return la.size() == lb.size() and la.map(func(e): return e[1][0]) == lb.map(func(e): return e[1][0])
	return la == lb


# With a host and two others: the host's presses, a guest's, and what the others see.
func _online() -> void:
	main.port_edit.text = str(port)
	main.name_edit.text = "Abe"
	main._on_host_pressed()
	net = main.net
	net.any_copy = true
	net.hide_time = 600.0
	main._times_given = true
	net.set_next_round(false, 30.0)
	var ben: Guest = await join("Ben")
	var cal: Guest = await join("Cal")
	net.forced_roles = {"Abe": "demon", "Ben": "angel", "Cal": "demon"}
	net.start_round()
	net.phase_time = 600.0
	await wait_for(func(): return ben.net.remotes.size() == 2 and cal.net.remotes.size() == 2)
	net._set_phase("hunting", 600.0)
	await pause(0.5)
	var p = main.player
	p.force_possess(PUMPKIN)
	await wait_for(func(): return theirs(ben) != null and ben.net.remotes[net.my_eid].form == PUMPKIN and theirs(cal) != null and cal.net.remotes[net.my_eid].form == PUMPKIN)
	await pause(0.3)
	# the host's pumpkin, as an angel and a fellow demon see it
	var frames_of := {"their own": [], "an angel's": [], "a demon's": []}
	var views := {"their own": func(): return p._prop_visual(), "an angel's": func(): return theirs(ben), "a demon's": func(): return theirs(cal)}
	await _ten(func(): p.try_animate(), views, frames_of)
	for w: String in frames_of:
		check(not -1 in frames_of[w] and frames_of[w].max() <= (1 if w == "their own" else 4), "the host as a pumpkin, on %s screen: frames from press to light %s" % [w, frames_of[w]])

	# a guest's: their own game shows it at once, the host's and the angel's after the way there
	var rec: Dictionary = net.peers[cal.id]
	var body := Presser.new()
	cal.add_child(body)
	cal.player = body
	var at: Vector3 = rec["pos"]
	var say := func(form: String) -> void:
		for i in 6:
			cal.net.c_state.rpc_id(1, at, 0.0, form, false)
			await pause(0.04)
	body.become(PUMPKIN)
	await say.call(PUMPKIN)
	await wait_for(func(): return rec["form"] == PUMPKIN and ben.net.remotes[rec["eid"]].form == PUMPKIN)
	await pause(0.3)
	frames_of = {"their own": [], "the host's": [], "an angel's": []}
	views = {"their own": func(): return body.visual_root.get_child(-1), "the host's": func(): return net.remotes[rec["eid"]]._visual, "an angel's": func(): return ben.net.remotes[rec["eid"]]._visual}
	await _ten(func(): cal.net.on_local_animate(body.press()), views, frames_of)
	for w: String in frames_of:
		check(not -1 in frames_of[w] and frames_of[w].max() <= (1 if w == "their own" else 6), "a guest as a pumpkin, on %s screen: frames from press to light %s" % [w, frames_of[w]])

	# a line that stood still hands over several presses at once
	for i in 5:
		cal.net.on_local_animate(body.press())
	await pause(0.3)
	check(views.values().all(func(v): return is_as(v.call(), body.anim_presses % 2 == 1)), "five presses that arrive together: every screen the same (%d)" % body.anim_presses)

	# far too many: most are let go by, but the last one counts
	var shown_before: int = ben.net.remotes[rec["eid"]]._visual.get_node("PropAnim").presses
	var showed := {}
	for i in 121:
		cal.net.on_local_animate(body.press())
		if i % 10 == 0:
			await process_frame
		showed[ben.net.remotes[rec["eid"]]._visual.get_node("PropAnim").presses] = true
	await pause(1.6)
	showed.erase(shown_before)
	check(showed.size() <= NetGame.FLIPS_A_SECOND + 1, "121 presses in one go: the others get no more than %d a second" % NetGame.FLIPS_A_SECOND)
	check(views.values().all(func(v): return is_as(v.call(), body.anim_presses % 2 == 1)), "...and every screen ends as the presser's own (%d)" % body.anim_presses)
	check(not peers_blamed(cal), "...nobody is called a cheat for it")

	# E right after changing into another one: the shape is still on its way
	body.become(GRIN)
	cal.net.on_local_form()
	cal.net.on_local_animate(body.press())
	await say.call(GRIN)
	await wait_for(func(): return ben.net.remotes[rec["eid"]].form == GRIN and lit(ben.net.remotes[rec["eid"]]._visual), 1.5)
	check(rec["form"] == GRIN and views.values().all(func(v): return lit(v.call())), "a press that gets here before their new shape does: lit for everybody once it is here")
	p.force_possess(GRIN)
	p.try_animate()
	await pause(0.6)
	check([p._prop_visual(), theirs(ben), theirs(cal)].all(func(v): return lit(v)), "the host changes and presses in the same moment: lit for everybody")

	# refused for good (the host has them down as something else): their own screen goes back
	body.become(PUMPKIN)
	cal.net.on_local_animate(body.press())
	check(lit(body.visual_root.get_child(-1)), "(pressed as a shape the host never hears of: lit on their own screen)")
	await pause(NetGame.ANIM_OWED + 0.5)
	check(rec["form"] == GRIN and lit(net.remotes[rec["eid"]]._visual) and body.anim_presses == rec["anim_n"], "...and then as the host has it (%d)" % body.anim_presses)
	body.become(PUMPKIN)
	await say.call("")
	cal.net.on_local_animate(body.press())
	await pause(NetGame.ANIM_OWED + 0.5)
	check(dark(body.visual_root.get_child(-1)) and body.anim_presses == 0, "...and out again when the host has them as nothing at all")


func peers_blamed(g: Guest) -> bool:
	return net.cheat_log.any(func(l): return str(net.peers[g.id]["name"]) in str(l))


# Ten presses, 8 a second; per screen how many frames till it shows (-1: never, before the next one).
func _ten(press: Callable, views: Dictionary, out: Dictionary) -> void:
	for i in 10:
		var on := i % 2 == 0
		var at := Time.get_ticks_msec()
		var f := Engine.get_process_frames()
		press.call()
		var left := views.keys()
		# (and eight frames at the least: on a busy PC one frame can take longer than all of EVERY, and nothing was looked at after it)
		while Time.get_ticks_msec() - at < EVERY * 1000.0 or Engine.get_process_frames() - f < 8:
			for w in left.duplicate():
				if is_as(views[w].call(), on):
					out[w].append(Engine.get_process_frames() - f)
					left.erase(w)
			await process_frame
		for w in left:
			out[w].append(-1)
