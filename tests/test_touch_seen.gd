# Whoever runs into a loose prop sends it off, and on every screen it has to set off as they are SEEN to touch it. (Everybody sees the others a tenth of
# a second late, remote_player.gd INTERP_DELAY, and a knocked prop at once: a pillow at a run was still more than a meter away when things set off
# before it, as if by a magnet.) Side by side on the stage of test_thuds.gd: a guest's own screen, the host's, and two other guests', on a good
# line and a bad one; the runner's own line quick, 130 ms there and back, or from a slow PC that sends its words in bunches.
#   godot --headless -s res://tests/test_touch_seen.gd        (NOT with --fixed-fps: other players go by the real clock. -- --only=lines,props,host,disguise)
#   ... -- --table        many small props, only the numbers
extends "res://tests/test_thuds.gd"

const Sizes = preload("res://tools/prop_sizes.gd")
const SCREENS := ["their own screen", "the host's screen", "another screen", "another on a bad line"]
const TOUCH := 0.12         # m: so near is as good as touching it (a box is up to that much bigger than what it stands for; and a step of a run is 0.2)
const FROM := -3.4          # m along x: where the run begins. What is run into stands at 0

var delay := 0.0            # s a word takes from the runner to the host, and back
var bunch := 1              # steps the runner's PC takes for a picture: what it says goes out all at once at the end of one
var out_box := []           # [[when it is there, what], ...]: from the runner
var in_box := []            # ...and to them
var asleep := false         # their game stands still: it says nothing, and hears nothing till it wakes up
var targets := {}           # screen -> what stands there
var parts := {}             # what the visible part of a prop reaches past its foot: type -> AABB
var began := {}             # screen -> [when it set off, how far off the runner was drawn]
var host_runs := false      # it is the host who runs (then "their own screen" is his)


func _run() -> void:
	ears = Ears.new()
	ears.what = _listen
	root.add_child(ears)
	await frames(5)
	await start({"size": 60, "random_props": 0, "pieces": []})
	main.time_left = -1.0
	player.bumped.disconnect(main._on_player_bumped)
	player.bumped.connect(_ran_into)
	_net()
	host._get_or_make_remote(host.peers[PLAYER]["eid"]).net = host
	main.net = host
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--only="))
	var wanted := func(part: String) -> bool: return only.is_empty() or part in only[0].trim_prefix("--only=").split(",")
	await _measure("crate", "crate", false, 0.0, 1)   # (the first go: everything is loaded, and the others' clocks are known)
	if "--table" in OS.get_cmdline_user_args():
		await _table()
	else:
		if wanted.call("lines"):
			await _touches("furniture/pillow_A", "furniture/pillow_A", true, 0.0, 1)
			await _touches("furniture/pillow_A", "furniture/pillow_A", true, 0.065, 1)
			await _touches("furniture/pillow_A", "furniture/pillow_A", false, 0.065, 1)
			await _touches("furniture/pillow_A", "furniture/pillow_A", true, 0.065, 4)
		if wanted.call("props"):
			await _touches("furniture/pillow_A", "crate", true, 0.065, 1)
			await _touches("books", "lamp", true, 0.065, 1)
			await _touches("barrel", "pumpkin", true, 0.065, 1)
		if wanted.call("host"):
			host_runs = true
			await _touches("furniture/pillow_A", "crate", true, 0.0, 1)
			await _touches("furniture/pillow_A", "books", false, 0.0, 1)
			host_runs = false
		if wanted.call("words"):
			await _the_same_words()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# What a prop shows, from its foot, as it stands.
func shows(type: String) -> AABB:
	if not parts.has(type):
		var v := PropLib.make_visual(type)
		var pts := PackedVector3Array()
		Sizes._tris(v, Transform3D.IDENTITY, pts)
		v.free()
		var box := AABB(pts[0], Vector3.ZERO)
		for p in pts:
			box = box.expand(p)
		parts[type] = box
	return parts[type]


# The runner's game says that they have run into it.
func _ran_into(thing: Node, push: Vector3) -> void:
	if thing != targets.get("their own screen"):
		return
	if host_runs:
		host._bump(1, int(thing.get_meta("prop_index")), -1, push)
	else:
		out_box.append(["bump", push])


# The words between them: as in test_thuds.gd, but the runner has a line of their own, both ways, and maybe a slow PC.
func _mail() -> void:
	tick += 1
	var t := here()
	if host_runs:
		var me_there: Dictionary = host.peers[1]
		me_there.merge({"pos": player.global_position + Vector3(0, 0, HOSTS - MINE), "yaw": player.shown_yaw(), "form": player.possessed_type, "pose": player.prop_pose(), "at": NetGame.tick_time()}, true)
	elif tick % 2 == 0 and not asleep:
		out_box.append(["state", [player.global_position + Vector3(0, 0, HOSTS - MINE), player.shown_yaw(), player.possessed_type, player.flying, player.sneaking, player.prop_pose(), NetGame.tick_time(), player.ride_at]])
	if tick % bunch == 0:
		for w: Array in out_box:
			in_box.append([t + delay, "host", w])
		out_box.clear()
	var is_due := func(m: Array) -> bool: return m[0] <= t and (m[1] == "host" or tick % bunch == 0 and not asleep)   # (a slow PC hears between two pictures, too)
	var due := in_box.filter(is_due)
	in_box = in_box.filter(func(m: Array) -> bool: return not is_due.call(m))
	for m: Array in due:
		if m[1] == "me":
			_told_me(m[2][0], m[2][1])
			continue
		wire.sender = PLAYER
		if m[2][0] == "state":
			host.c_state.callv(m[2][1])
		else:
			host.c_bump(int(targets["the host's screen"].get_meta("prop_index")), -1, m[2][1])
	if tick % 3 == 0:
		host._relay_states()
	for m: Array in wire.sent:
		if m[1] == "s_fx" and m[0] == PLAYER:
			in_box.append([t + delay, "me", m[2]])
		elif m[1] == "s_affected" and m[0] == PLAYER:
			in_box.append([t + delay, "me", ["affected", m[2]]])
		elif m[1] == "s_correct" and m[0] == PLAYER:
			in_box.append([t + delay, "me", ["put back", m[2]]])
		elif m[0] == 2 and m[1] == "s_fx":
			for g: Array in games:
				g[5].append([t + g[2], "fx", m[2]])
		elif m[0] == 2 and m[1] == "s_states":
			for g: Array in games:
				if randf() >= g[4]:
					g[5].append([t + g[2] + randf() * g[3], "rows", m[2][0]])
	wire.sent.clear()
	for g: Array in games:
		var off := Vector3(0, 0, LANES[g[1]] - HOSTS)
		var now_here: Array = g[5].filter(func(m: Array) -> bool: return m[0] <= t)
		g[5] = g[5].filter(func(m: Array) -> bool: return m[0] > t)
		for m: Array in now_here:
			if m[1] == "rows":
				g[0].s_states(m[2].map(func(row: Array) -> Array:
					var r := row.duplicate()
					r[1] += off
					return r))
			elif m[2][0] == "knock" and targets.has(g[1]):   # (after a long picture one may still be on its way when all is put away)
				main._knock_here(int(targets[g[1]].get_meta("prop_index")), m[2][1][1])
		for b: Node3D in g[0].remotes.values():
			b.collision_layer = 0
	for b: Node3D in host.remotes.values():
		b.collision_layer = 0


func _told_me(what: String, args: Array) -> void:
	if what == "knock" and targets.has("their own screen"):
		main._knock_here(int(targets["their own screen"].get_meta("prop_index")), args[1])


# How far apart are they as they are drawn there, along the run? (what is seen of each, not their boxes)
func between(screen: String) -> float:
	var it: Node3D = targets[screen]
	var who: Node3D = _runner(screen)
	var a := _reach(who.global_transform * _built(who), str(player.possessed_type), who)
	var b := (it.get_meta("stands") as Transform3D) * shows(str(it.get_meta("prop_type")))   # (from where it stood: something light has gone 25 cm by the first picture)
	return b.position.x - a.end.x


func copy_of(g: Node) -> Node3D:
	return g.remotes.get(host.peers[1 if host_runs else PLAYER]["eid"])


func _runner(screen: String) -> Node3D:
	if screen == "their own screen":
		return player._prop_visual()
	return copy_of(host if screen == "the host's screen" else games[0][0] if screen == "another screen" else games[1][0])._visual


func _built(_who: Node3D) -> Transform3D:
	return Transform3D.IDENTITY


func _reach(xf: Transform3D, type: String, _who: Node3D) -> AABB:
	return xf.orthonormalized() * shows(type)


func _listen() -> void:
	super()
	for screen: String in targets:
		if not is_instance_valid(targets[screen]):
			continue
		if not began.has(screen) and targets[screen].get_meta("stands").origin.distance_to(targets[screen].global_position) > 0.004:
			began[screen] = [here(), between(screen)]


# They run at it, `running` or at a walk. How far off is what they look like when it sets off?
func _measure(as_type: String, into: String, running: bool, line_s: float, picture: int) -> Dictionary:
	delay = line_s
	bunch = picture
	await ready_up(as_type, Vector3(FROM - PropLib.dims(into).x * 0.5, 0, 0))
	targets = {}
	began = {}
	for screen: String in screens():
		targets[screen] = real(into, Vector3(0, 0, LANES[screen]))
		targets[screen].set_meta("stands", targets[screen].global_transform.orthonormalized())
	await frames(10)
	longest = 0.0
	player.pivot.rotation.y = 0.0
	player.test_input = {"dir": Vector2(1, 0), "run": running}
	var t0 := here()
	while here() - t0 < 1.6 and began.size() < screens().size():
		await physics_frame
	player.test_input = {}
	await create_timer(0.4).timeout
	var out := began.duplicate()
	var them := targets.values()
	targets = {}
	for n: Node in them:
		n.queue_free()
	in_box.clear()
	out_box.clear()
	await put_away()
	delay = 0.0
	bunch = 1
	return out


func screens() -> Array:
	return SCREENS.filter(func(s: String) -> bool: return not (host_runs and s == "the host's screen"))


func ready_up(type: String, at: Vector3) -> void:
	if host_runs:
		things = {}
		await hide_as(type, at + Vector3(0, 0, MINE))
		me = player
		await create_timer(0.6).timeout
		return
	await super(type, at)
	for name: String in ["a real prop", "a practice bot"]:   # (not wanted here)
		things[name].queue_free()
		things.erase(name)


func put_away() -> void:
	if host_runs:
		player.unpossess()
		await frames(20)
		return
	things["a real prop"] = Node3D.new()
	things["a practice bot"] = Node3D.new()
	await super()


func _touches(as_type: String, into: String, running: bool, line_s: float, picture: int) -> void:
	for go in GOES:
		var got: Dictionary = await _measure(as_type, into, running, line_s, picture)
		if longest > BUSY and go < GOES - 1:
			print("once more (longest picture %.0f ms)" % (longest * 1000.0))
			continue
		print("\n%s%s %s into %s, %.0f ms there and back%s (longest picture %.0f ms)" % ["the host: " if host_runs else "", as_type, "runs" if running else "walks", into, line_s * 2000.0, "" if picture == 1 else ", %d pictures a second" % (60 / picture), longest * 1000.0])
		for screen: String in screens():
			var off: float = got.get(screen, [0.0, INF])[1]
			check(off < TOUCH + longest * 3.0, "%s: it sets off %s" % [screen, "with them %.0f cm away" % (off * 100.0) if off > 0.0 else "as they are over it"])
		return


# Who runs into somebody who looks like a crate, and into a real crate: the same words, to the same people, at the same moment.
func _the_same_words() -> void:
	print("\nthe words of a touch: a real crate, and somebody who looks like one")
	host.peers[4] = host._new_record("Crate")   # (somebody else, disguised)
	var rec: Dictionary = host.peers[4]
	rec["role"] = "demon"
	host._new_body(rec)
	rec["in_round"] = true
	host._reset_round_mirrors(rec)
	var at := Vector3(6, 0, HOSTS)
	host._place(rec, at)
	rec["form"] = "crate"
	var body: Node3D = host._get_or_make_remote(rec["eid"])
	body.net = host
	body.snap = true
	var crate := real("crate", at + Vector3(0, 0, 3))
	for i in 20:   # (lying still)
		body.apply_state(at, 0.0, "crate", "demon", NetGame.tick_time())
		await frames(2)
	host.peers[PLAYER]["pos"] = at + Vector3(-1, 0, 1.5)
	host.set_physics_process(false)
	physics_frame.disconnect(_mail)
	wire.sent.clear()
	var said := {}     # "to whom, what, which" -> when
	wire.sender = PLAYER
	var t0 := here()
	host.c_bump(int(crate.get_meta("prop_index")), -1, Vector3(5, 0, 0))
	host.c_bump(-1, int(rec["eid"]), Vector3(5, 0, 0))
	var from := {"crate": crate.global_position, "body": middle(body)}
	var went_at := {}
	while here() - t0 < 0.5:
		for m: Array in wire.sent:
			var what := str(m[2][0]) if m[1] == "s_fx" else str(m[1])
			var which := "a prop" if what == "knock" or what == "shoved" and (m[2][1][0] as Vector3).z > at.z + 1.5 else "somebody"
			said.get_or_add("%d %s %s" % [m[0], what, which], []).append(here() - t0)
		wire.sent.clear()
		if not went_at.has("a prop") and crate.global_position.distance_to(from["crate"]) > 0.004:
			went_at["a prop"] = here() - t0
		if not went_at.has("somebody") and middle(body).distance_to(from["body"]) > 0.004:
			went_at["somebody"] = here() - t0
		await process_frame
	for q: Array in [[PLAYER, 0.0, "whoever did it"], [2, 0.1, "somebody else"], [4, 0.1, "the one who was run into"]]:
		var real_one: Array = said.get("%d shoved a prop" % q[0], [INF])
		var them: Array = said.get("%d shoved somebody" % q[0], [INF])
		check(real_one.size() == 1 and them.size() == 1 and absf(real_one[0] - them[0]) < 0.03 and absf(real_one[0] - q[1]) < 0.05, "%s hears of both at once, %.2f s after (%.2f and %.2f s)" % [q[2], q[1], real_one[0], them[0]])
	check(said.get("4 s_shoved somebody", []).size() == 1, "...and who was run into gets that shove once")
	check(said.get("%d knock a prop" % PLAYER, []).size() == 1 and said.get("2 knock a prop", []).size() == 1, "everybody is told once to send the real one off")
	check(went_at.has("a prop") and went_at.has("somebody") and absf(went_at.get("a prop", 0.0) - went_at.get("somebody", INF)) < 0.05 and went_at["a prop"] > 0.08, "on the host's own screen both set off together, as the runner is seen to get there (%.2f and %.2f s)" % [went_at.get("a prop", INF), went_at.get("somebody", INF)])
	physics_frame.connect(_mail)
	host._remove_remote(rec["eid"])
	host.peers.erase(4)
	crate.queue_free()
	await frames(5)


func _table() -> void:
	print("cm between them as it sets off: own screen, host's, another, another on a bad line")
	for l: Array in [[0.0, 1], [0.065, 1], [0.065, 4]]:
		for into: String in ["furniture/pillow_A", "books", "lamp", "crate", "pumpkin", "pot", "sarge_penguin", "halloween/lantern_standing", "weapon_quiver", "restaurant/pot_A"]:
			var got: Dictionary = await _measure("furniture/pillow_A", into, true, l[0], l[1])
			print("%3.0f ms, %2d fps  %-28s %s" % [l[0] * 2000.0, 60 / l[1], into, "  ".join(SCREENS.map(func(s: String) -> String: return "%6.1f" % (got[s][1] * 100.0) if got.has(s) else "     -"))])
