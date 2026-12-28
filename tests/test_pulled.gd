# A demon caught in a Vacuum Orb is dragged in, in one go: not flung a step, stopped dead, and flung again. On their own screen, the host's, and another
# guest's; disguised or not, standing still or running for it; on a quick line, at 130 ms there and back, and on a slow PC. The orb drags them along the
# floor, as it does the real props: never up against what is over their heads.
#   godot --headless -s res://tests/test_pulled.gd        (NOT with --fixed-fps: other players go by the real clock. -- --only=still,runs,over,fly)
extends "res://tests/test_touch_seen.gd"

const DECK := 40.0          # m along x: a deck to walk under, there
const UNDER := 3.5          # ...its underside, m up
const JOLT := 8.0           # m/s: nobody goes faster than that in an orb, standing still...
const FLING := 20.0         # ...nor than that running, as others see it (by themselves they run 10; it was 35 to 48 on a slow line)

var paths := {}             # screen -> [[when, where], ...]
var orb_at := Vector3.ZERO
var last_look := 0.0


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
	for l: Array in [[0.0, 1], [0.065, 1], [0.065, 4]]:
		if wanted.call("still"):
			await _dragged("crate", false, l[0], l[1])
			await _dragged("", false, l[0], l[1])
		if wanted.call("runs"):
			await _dragged("crate", true, l[0], l[1])
			await _dragged("", true, l[0], l[1])
	if wanted.call("over"):
		await _under_a_deck()
	if wanted.call("fly"):
		await _up_against_it()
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


func _put(as_type: String, at: Vector3) -> void:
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


# One orb goes off 3 m from them. How do they go, on every screen?
func _pull(as_type: String, runs: bool, line_s: float, picture: int, center := Vector3(3, 0.5, 0), at := Vector3.ZERO) -> void:
	delay = line_s
	bunch = picture
	paths = {}
	await _put(as_type, at + Vector3(0, 0, MINE))
	things = {}
	if as_type != "" and not runs:
		things["a real prop"] = real(as_type, at + Vector3(6, 0, MINE))   # (the same way off, on the other side)
	await frames(5)
	longest = 0.0
	orb_at = center + Vector3(0, 0, HOSTS)
	main._vacuum_at(orb_at)
	player.pivot.rotation.y = 0.0
	player.test_input = {"dir": Vector2(-1, 0), "run": true} if runs else {}
	await create_timer(Skills.vacuum_time()).timeout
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


func _dragged(as_type: String, runs: bool, line_s: float, picture: int) -> void:
	for go in GOES:
		await _pull(as_type, runs, line_s, picture)
		if longest <= BUSY:
			break
		if go < GOES - 1:
			print("once more (longest picture %.0f ms)" % (longest * 1000.0))
	print("\n%s, %s, %.0f ms there and back%s (longest picture %.0f ms)" % ["as a " + as_type if as_type != "" else "in their own body", "running away" if runs else "standing still", line_s * 2000.0, "" if picture == 1 else ", %d pictures a second" % (60 / picture), longest * 1000.0])
	for screen: String in paths:
		var h := _how(paths[screen], Vector3(3, 0, 0))
		var what := "%s: %.1f m/s at most, sets off %d times, ends %.1f m from the middle (nearest %.1f)" % [screen, h[0], h[1], h[2], h[3]]
		if screen == "a real prop":
			print("      " + what)
		else:
			check(h[0] < (FLING if runs else JOLT) and h[1] <= 1 + int(runs) and h[3] < 2.6 and (runs or h[2] < 1.0), what)


# It goes off against a shelf, higher up than they stand, under a deck.
func _under_a_deck() -> void:
	print("\nunder a deck %.1f m up" % UNDER)
	for as_type: String in ["crate", ""]:
		for up: float in [0.5, 1.6, 2.4]:
			await _pull(as_type, false, 0.065, 1, Vector3(DECK - 18.0, up, 0), Vector3(DECK - 20.0, 0, 0))
			var h := _how(paths["their own screen"], Vector3(DECK - 18.0, 0, 0))
			check(h[4] < 0.5, "%s, the orb %.1f m up: they stay on the floor (%.1f m up at most, %.1f m/s)" % ["as a crate" if as_type != "" else "in their own body", up, h[4], h[0]])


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
