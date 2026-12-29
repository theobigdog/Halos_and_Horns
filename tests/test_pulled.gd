# A demon caught in a Vacuum Orb is dragged in, in one go: not flung a step, stopped dead, and flung again. On their own screen, the host's, and another
# guest's; disguised or not, standing still or running for it; on a quick line, at 130 ms there and back, and on a slow PC. The orb drags them along the
# floor, as it does the real props: never up against what is over their heads. Weakest at the rim of its reach: who runs gets out from there, near the
# middle nobody does, and standing still helps nobody (Dec 29).
#   godot --headless -s res://tests/test_pulled.gd        (NOT with --fixed-fps: other players go by the real clock. -- --only=shape,still,runs,over,fly,punch,stops)
extends "res://tests/test_touch_seen.gd"

const Vortex := preload("res://scripts/vortex.gd")
const DECK := 40.0          # m along x: a deck to walk under, there
const UNDER := 3.5          # ...its underside, m up
const JOLT := 10.0          # m/s: nobody is seen going faster than that in an orb, standing still (it drags them 5.7; at 15 pictures a second and 130 ms others see up to 9)...
const FLING := 20.0         # ...nor than that running, as others see it (by themselves they run 10; it was 35 to 48 on a slow line)
const BACK := 0.2           # m: on their way in nobody is seen further back out than that
const RIM := 3.9            # m from the middle: near the rim (4.5 m)...
const DEEP := 2.0           # ...and well inside
const NOTICE := 0.35        # s until they run for it

var paths := {}             # screen -> [[when, where], ...]
var orb_at := Vector3.ZERO
var last_look := 0.0
var put_back := 0           # how often the host had them somewhere else than they say


func _run() -> void:
	ears = Ears.new()
	ears.what = _listen
	root.add_child(ears)
	await frames(5)
	await start({"size": 60, "random_props": 0, "pieces": [block(Vector3(DECK - 20.0, UNDER + 0.15, MINE), Vector3(14, 0.3, 5.5)), block(Vector3(DECK - 20.0, UNDER + 0.15, HOSTS), Vector3(14, 0.3, 5.5))]})
	main.time_left = -1.0
	_net()
	host._get_or_make_remote(host.peers[PLAYER]["eid"]).net = host
	main.net = host
	main.mode = "online"
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--only="))
	var wanted := func(part: String) -> bool: return only.is_empty() or part in only[0].trim_prefix("--only=").split(",")
	if wanted.call("shape"):
		_shape()
	for l: Array in [[0.0, 1], [0.065, 1], [0.065, 4]]:
		for as_type: String in ["crate", ""]:
			if wanted.call("still"):
				for from: float in [3.0, RIM]:
					await _dragged(as_type, false, l[0], l[1], from)
			if wanted.call("runs"):
				for from: float in [DEEP, RIM]:
					await _dragged(as_type, true, l[0], l[1], from)
	if wanted.call("over"):
		await _under_a_deck()
	if wanted.call("fly"):
		await _up_against_it()
	if wanted.call("punch"):
		await _punched_under_a_board()
	if wanted.call("stops"):
		await _while_their_game_stands_still()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


func _told_me(what: String, args: Array) -> void:
	var off := Vector3(0, 0, MINE - HOSTS)
	if what == "affected":
		main.online_affected(args[0] + off, args[1], args[2], args[3])
	elif what == "vortex":
		main.fx("vortex", [args[0] + off, args[1], int(args[2]) + 1000])
	elif what == "vortex_caught":
		main.fx("vortex_caught", [int(args[0]) + 1000, args[1]])
	elif what == "put back":
		put_back += 1
		main.online_correct(args[0] + off)


func _listen() -> void:
	longest = maxf(longest, here() - last_look)
	last_look = here()
	if orb_at == Vector3.ZERO:
		return
	for screen: String in ["their own screen", "the host's screen", "another screen"]:
		if screen == "their own screen":
			continue
		var n: Node3D = copy_of(host if screen == "the host's screen" else games[0][0])
		if n != null:
			paths.get_or_add(screen, []).append([here(), n.global_position - Vector3(0, 0, LANES[screen])])
	if things.has("a real prop") and is_instance_valid(things["a real prop"]):
		paths.get_or_add("a real prop", []).append([here(), things["a real prop"].global_position - Vector3(0, 0, MINE)])


# (their own screen goes by the steps of the game, whatever this PC is busy with meanwhile)
func _mail() -> void:
	super()
	if orb_at != Vector3.ZERO:
		paths.get_or_add("their own screen", []).append([tick / 60.0, player.global_position - Vector3(0, 0, MINE)])


# Back to the start for the next go. (The host first, with nothing of the last go under way any more: hearing of them there while it still had them behind
# the wall, it refused that and put them back behind it.)
func _put(as_type: String, at: Vector3) -> void:
	in_box.clear()
	out_box.clear()
	wire.sent.clear()
	host._place(host.peers[PLAYER], at + Vector3(0, 0, HOSTS - MINE))
	if as_type != "":
		await hide_as(as_type, at)
	else:
		player.unpossess()
		player.test_input = {}
		player.velocity = Vector3.ZERO
		player.global_position = at + Vector3.UP * 0.02
		player.rotation.y = 0.0
		await frames(12)
	var rec: Dictionary = host.peers[PLAYER]
	host._place(rec, player.global_position + Vector3(0, 0, HOSTS - MINE))
	rec["grace_until"] = 0.0
	rec["moved_until"] = 0.0
	rec["hatred"] = 100.0
	player.skill_lock = 0.0
	await create_timer(0.8).timeout
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() > 0.3:
		check(false, "they stand at the start (%.2f m from it)" % player.global_position.distance_to(at))
	put_back = 0   # (from here on it counts)


# How hard it drags, by the numbers alone.
func _shape() -> void:
	print("\nhow hard it drags")
	var softer := []
	var ends := 0.0
	for age: float in [0.0, 0.8, 1.6, 2.3]:
		var reach := Vortex.radius_at(age)
		var last := 0.0
		var r := reach - 0.01
		while r > Vortex.DEMON_NEAR + Vortex.DEMON_SOFT:
			var v := Vortex._demon_speed(Vector3(r, 0, 0), age)
			if v <= last:
				softer.append("%.1f m at %.1f s" % [r, age])
			last = v
			r -= 0.1
	check(softer.is_empty(), "the nearer the middle the harder, all through (%s)" % [softer])
	var rim := Vortex._demon_speed(Vector3(Skills.vacuum_radius() - 0.01, 0, 0), 0.0)
	var walks: float = player.DEMON_SPEED * player.DRAG_STEER
	check(rim > 0.5 and rim < walks * 0.5, "at the rim it is weak: %.1f m/s, and whoever walks against it does %.1f" % [rim, walks])
	var deep := Vortex._demon_speed(Vector3(1.4, 0, 0), 0.0)
	check(deep > walks * player.RUN_MULTIPLIER, "near the middle nobody gets away: %.1f m/s, and whoever runs against it does %.1f" % [deep, walks * player.RUN_MULTIPLIER])
	check(Vortex._demon_speed(Vector3(Skills.vacuum_radius() + 0.01, 0, 0), 0.0) == 0.0 and Vortex._demon_speed(Vector3(1, 0, 0), Skills.vacuum_time()) == 0.0, "out of its reach, or once it is over, nothing")
	for from: float in [0.7, 1.5, 3.0, 4.0, 4.45]:   # (a practice demon goes by these steps: main.gd _vacuum_pulse)
		var off := Vector3(from, 0, 0)
		for n in int(Skills.vacuum_time() / Skills.VACUUM_PULSE) + 1:
			off = Vortex.dragged(off, n * Skills.VACUUM_PULSE, Skills.VACUUM_PULSE)
		ends = maxf(ends, off.length())
	check(ends < Vortex.DEMON_NEAR + 0.15, "whoever stands still ends up at the middle, from the rim too (%.2f m from it at most)" % ends)


# One orb goes off so far from them. How do they go, on every screen?
func _pull(as_type: String, runs: bool, line_s: float, picture: int, center := Vector3(3, 0.5, 0), at := Vector3.ZERO) -> void:
	delay = line_s
	bunch = picture
	paths = {}
	await _put(as_type, at + Vector3(0, 0, MINE))
	things = {}
	if as_type != "" and not runs:
		things["a real prop"] = real(as_type, Vector3(center.x * 2.0 - at.x, at.y, at.z + MINE))   # (the same way off, on the other side)
	await frames(5)
	longest = 0.0
	orb_at = center + Vector3(0, 0, HOSTS)
	main._vacuum_at(orb_at)
	player.pivot.rotation.y = 0.0
	player.test_input = {}
	await create_timer(NOTICE).timeout
	player.test_input = {"dir": Vector2(-1, 0), "run": true} if runs else {}
	await create_timer(Skills.vacuum_time() - NOTICE).timeout
	orb_at = Vector3.ZERO
	player.test_input = {}
	await create_timer(1.8).timeout
	if things.has("a real prop"):
		things["a real prop"].queue_free()
	things = {}
	in_box.clear()
	out_box.clear()
	player.unpossess()
	delay = 0.0
	bunch = 1
	await frames(10)


# [how fast at most, how often it went off again after it had come to a stop, how near the middle it was in the end, the nearest, how high at most]
func _how(path: Array, center: Vector3) -> Array:
	var top := 0.0
	var starts := 0
	var stopped := true
	var high := 0.0
	var i := 0
	var near := INF
	for j in range(1, path.size()):
		while path[j][0] - path[i + 1][0] > 0.08 and i + 1 < j:
			i += 1
		var dt: float = path[j][0] - path[i][0]
		if dt < 0.06:
			continue
		var d: Vector3 = path[j][1] - path[i][1]
		var v := Vector2(d.x, d.z).length() / dt
		top = maxf(top, v)
		if v > 2.0 and stopped:
			starts += 1
			stopped = false
		elif v < 0.4:
			stopped = true
		var off: Vector3 = path[j][1] - center
		near = minf(near, Vector2(off.x, off.z).length())
		high = maxf(high, path[j][1].y)
	var last: Vector3 = path[-1][1] - center
	return [top, starts, Vector2(last.x, last.z).length(), near, high]


# How evenly are they dragged in, from where they turn round to the nearest they get? [how fast at most, how often it went off again after it had all but
# stopped, how far back out at worst, how often they set off outward in all]. Out they only go by their own legs: once before it has them, once as it lets
# them go. (All starts were counted as one, on the whole way: whoever was let go near the rim and ran on failed, and so did somebody a slow PC was heard
# of from too late, whom the others see run on a little too far and put right in one picture, orb or no orb. The old pull, put back for a try, fails
# in every case: 11 to 32 m/s, 2 m back, 6 or 7 times out.)
func _evenly(path: Array, center: Vector3) -> Array:
	var off := path.map(func(p: Array) -> float: return Vector2(p[1].x - center.x, p[1].z - center.z).length())
	var gone := [0.0]   # m of way up to there
	for j in range(1, path.size()):
		gone.append(gone[-1] + Vector2(path[j][1].x - path[j - 1][1].x, path[j][1].z - path[j - 1][1].z).length())
	var speed := [0.0]
	var out := [false]
	var i := 0
	for j in range(1, path.size()):
		while path[j][0] - path[i + 1][0] >= 0.08 and i + 1 < j:
			i += 1
		var dt: float = path[j][0] - path[i][0]
		speed.append((gone[j] - gone[i]) / dt if dt >= 0.06 else 0.0)
		out.append(off[j] > off[i])
	var nearest := off.find(off.min())
	var turn := off.find(off.slice(0, nearest + 1).max())
	while turn < nearest and speed[turn] >= 0.4:
		turn += 1
	var top := 0.0
	var starts := 0
	var back := 0.0
	var low := INF
	var stopped := true
	for j in range(turn, nearest + 1):
		low = minf(low, off[j])
		back = maxf(back, off[j] - low)
		top = maxf(top, speed[j])
		if speed[j] > 2.0 and stopped:
			starts += 1
			stopped = false
		elif speed[j] < 0.4:
			stopped = true
	var outs := 0
	stopped = true
	for j in range(1, path.size()):
		if speed[j] > 2.0 and out[j] and stopped:
			outs += 1
			stopped = false
		elif speed[j] < 0.4 or not out[j]:
			stopped = true
	return [top, starts, back, outs]


# How far from the middle they are, so long after it went off.
func _off_at(path: Array, center: Vector3, s: float) -> float:
	for p: Array in path:
		if p[0] - path[0][0] >= s:
			return Vector2(p[1].x - center.x, p[1].z - center.z).length()
	return INF


func _dragged(as_type: String, runs: bool, line_s: float, picture: int, from: float) -> void:
	var center := Vector3(from, 0, 0)
	for go in GOES:
		await _pull(as_type, runs, line_s, picture, center + Vector3(0, 0.5, 0))
		if longest <= BUSY:
			break
		if go < GOES - 1:
			print("once more (longest picture %.0f ms)" % (longest * 1000.0))
	print("\n%s, %s, %.1f m from the middle, %.0f ms there and back%s (longest picture %.0f ms)" % ["as a " + as_type if as_type != "" else "in their own body", "running away" if runs else "standing still", from, line_s * 2000.0, "" if picture == 1 else ", %d pictures a second" % (60 / picture), longest * 1000.0])
	for screen: String in paths:
		var h := _how(paths[screen], center)
		var e := _evenly(paths[screen], center)
		var late := _off_at(paths[screen], center, 1.7)
		var what := "%s: %.1f m/s at most, ends %.1f m from the middle (nearest %.1f, after 1.7 s %.1f); dragged in: %.1f m/s at most, sets off %d times, %.2f m back at worst; %d times out; put back %d times" % [screen, h[0], h[2], h[3], late, e[0], e[1], e[2], e[3], put_back]
		if screen == "a real prop":
			print("      " + what)
		else:
			var right: bool = h[2] < 1.0 if not runs else late < 2.6 if from == DEEP else late > Skills.vacuum_radius() and h[3] > DEEP   # (held, or out of it)
			check(right and h[0] < (FLING if runs else JOLT) and e[0] < JOLT and e[1] <= 1 and e[2] < BACK and e[3] <= 2 * int(runs) and put_back == 0, what)


# It goes off against a shelf, higher up than they stand, under a deck.
func _under_a_deck() -> void:
	print("\nunder a deck %.1f m up" % UNDER)
	for as_type: String in ["crate", ""]:
		for up: float in [0.5, 1.6, 2.4, UNDER + 0.8]:   # (the last: up on the deck)
			await _pull(as_type, false, 0.065, 1, Vector3(DECK - 18.0, up, 0), Vector3(DECK - 20.0, 0, 0))
			var h := _how(paths["their own screen"], Vector3(DECK - 18.0, 0, 0))
			check(h[4] < 0.5 and put_back == 0, "%s, the orb %.1f m up: they stay on the floor (%.1f m up at most, %.1f m/s, put back %d times)" % ["as a crate" if as_type != "" else "in their own body", up, h[4], h[0], put_back])


# Nothing else holds them up there: they fly up against it, change what they look like (into something taller, too), and let go. Down they come.
func _up_against_it() -> void:
	print("\nflown up against the deck")
	player.loadout["demon"] = ["fly", "possess"]
	for forms: Array in [["", ""], ["books", "books"], ["books", "furniture/pillow_A"], ["books", "barrel"], ["", "crate"], ["books", "restaurant/fridge_A"]]:
		await _put(forms[0], Vector3(DECK - 20.0, 0, MINE))
		player.hatred = 100.0
		player.test_input = {"fly": true}
		await frames(110)
		var up: float = player.global_position.y
		if forms[1] != forms[0]:
			player.force_possess(forms[1])
		var got: String = player.possessed_type
		await frames(20)
		player.test_input = {}
		var from: float = player.global_position.y
		var hung := 0
		while hung < 180 and player.global_position.y > from - 0.1:
			await frames(1)
			hung += 1
		var fell := 0
		while fell < 180 and not player.is_on_floor():
			await frames(1)
			fell += 1
		check(up > 1.0 and hung < 15 and player.global_position.y < 0.3, "%s, changed into %s up there: let go, it is off the deck after %.2f s and down after %.2f" % [
				forms[0] if forms[0] != "" else "their own body", got if got != "" else "nothing", hung / 60.0, (hung + fell) / 60.0])
	player.unpossess()
	await frames(5)


# Something solid on both lanes, theirs and the host's.
func _solids(at: Vector3, size: Vector3) -> Array:
	return [MINE, HOSTS].map(func(z: float) -> Node3D:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = size
		b.add_child(c)
		main.world_root.add_child(b)
		b.global_position = at + Vector3(0, 0, z)
		return b)


# A flying dash hits them under a low board (a shelf, a table): it knocks them on along the floor. (It looked for the floor from 1.5 m over their feet,
# found the top of the board, and held them up against its underside for the whole second that a push lasts.)
func _punched_under_a_board() -> void:
	print("\npunched under a board 1.2 m up")
	var board := _solids(Vector3(-15, 1.2, 0), Vector3(9, 0.1, 3))
	for as_type: String in ["furniture/pillow_A", "books", "lamp"]:
		delay = 0.065
		paths = {}
		await _put(as_type, Vector3(-15, 0, MINE))
		var angel: Dictionary = host.peers[2]
		host._place(angel, Vector3(-16, 0, HOSTS))
		var fist: Node3D = host._get_or_make_remote(angel["eid"])
		fist.global_position = Vector3(-16, 0, HOSTS)
		await frames(3)
		orb_at = Vector3.ONE   # (for the paths)
		main._dash_watch.append([fist, Time.get_ticks_msec() / 1000.0 + 0.4])
		await create_timer(1.6).timeout
		orb_at = Vector3.ZERO
		var path: Array = paths["their own screen"]
		var high: float = path.reduce(func(m: float, p: Array) -> float: return maxf(m, p[1].y), 0.0)
		var held: float = path.filter(func(p: Array) -> bool: return p[1].y > 0.3).size() / 60.0
		var on: float = path[-1][1].x - path[0][1].x
		check(on > 1.0 and high < 0.3 and held == 0.0, "as a %s: knocked %.1f m on, %.2f m up at most, up there for %.2f s" % [as_type, on, high, held])
		player.unpossess()
	for b: Node in board:
		b.queue_free()
	delay = 0.0
	await frames(5)


# Their game stands still in the middle of it, for longer than the host lets a push last, too; on open ground, with a wall in between, with crates, and
# up a ledge that the orb lies on. Nobody is put back for it, the host has them where they are in the end, and nobody gets through the wall, on any screen.
func _while_their_game_stands_still() -> void:
	for between: String in ["open ground", "a wall in between", "crates in between", "up on a ledge"]:
		var there := _solids(Vector3(1.6, 1.0, 0), Vector3(0.3, 2.0, 3.0)) if between == "a wall in between" else _solids(Vector3(3.0, 0.5, 0), Vector3(2.0, 1.0, 3.0)) if between == "up on a ledge" else []
		for as_type: String in ["crate", ""]:
			for nap: float in [0.0, 0.7, 2.0]:
				if between == "crates in between":
					there = [real("crate", Vector3(1.7, 0, MINE)), real("crate", Vector3(1.7, 0, HOSTS))]
				var falls_asleep := func() -> void:
					await create_timer(0.8 + 0.7).timeout   # (_put takes the first 0.8 s)
					if nap <= 0.0:
						return
					asleep = true
					player.set_physics_process(false)
					await create_timer(nap).timeout
					player.set_physics_process(true)
					asleep = false
				falls_asleep.call()
				await _pull(as_type, false, 0.065, 1, Vector3(3, 1.5 if between == "up on a ledge" else 0.5, 0))
				var rec: Dictionary = host.peers[PLAYER]
				var apart: float = (rec["pos"] - player.global_position - Vector3(0, 0, HOSTS - MINE)).length()
				var far := 0.0
				var high := 0.0
				for screen: String in paths:
					if screen != "a real prop":
						for w: Array in paths[screen]:
							far = maxf(far, w[1].x)
							high = maxf(high, w[1].y)
				check(put_back == 0 and apart < 0.5 and (between != "a wall in between" or far < 1.45), "%s, %s, their game stands still for %.1f s: put back %d times, the host has them %.2f m from where they are (they got %.2f m on, %.2f m up)" % [
						between, "as a crate" if as_type != "" else "in their own body", nap, put_back, apart, far, high])
				if between == "crates in between":
					for c: Node in there:
						if is_instance_valid(c):
							c.queue_free()
					there = []
				await frames(5)
		for b in there:
			b.queue_free()
		await frames(5)
