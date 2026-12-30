# Every ball bounces, each time lower, till it rolls and lies still (Dec 29, Sara: "All balls ... should bounce up and down. The height to which they
# bounce should diminish with every bounce, like it does in real life"), and whoever is disguised as one bounces just as the real one does. Side by
# side: a real ball, a practice bot's, a disguised player and a decoy, for every kind there is (bounce.gd KINDS): dropped, shoved, off a ledge, under a
# low ceiling, down a slope. Then what only a player does: jumping, steering, Ctrl, and taking over with a key at any moment.
#   godot --headless --fixed-fps 60 -s res://tests/test_ball_bounce.gd        (-- --only=dropped,jumps   -- --balls=sport_basketball)
# On other people's screens and in their ears: test_thuds.gd (--only=balls). What the host lets pass: test_host_checks.gd.
extends "res://tests/test_shoves.gd"

const Bounce = preload("res://scripts/bounce.gd")
const Knock = preload("res://scripts/knock.gd")
const GameRules = preload("res://scripts/game_rules.gd")
const WHO := ["the real one", "a practice bot", "a disguised player", "a decoy"]
const LANES := [-12.0, -4.0, 4.0, 12.0]   # m along z, one each
const LEDGE := 1.5
const TOUCH := 0.012     # m over the floor: no higher than that it is down
const SEEN := 0.03       # m: lower bounces than that aren't measured

var balls := []


func drawn(n: Node3D) -> Transform3D:
	if n.has_method("walk_to"):   # (a decoy)
		var look: Node3D = n.get("_look")
		var b := look.global_transform.basis.orthonormalized()
		return Transform3D(b, look.global_position + b * Vector3(0.0, PropLib.height(n.form) * 0.5, 0.0))
	return super(n)


func hide_as(type_name: String, at: Vector3, turn := 0.0) -> void:
	main.time_left = main.HUNT_TIME   # (all the balls in one go take longer than a round: it ended, and the decoy was gone)
	player.pivot.rotation.y = 0.0   # (the view turns after whoever walks: forward would be another way each time)
	await super(type_name, at, turn)


func decoy(type: String, at: Vector3) -> Node3D:
	main._spawn_my_minion(at + Vector3.UP * 0.02, PropLib.type_names().find(type))
	var m: Node3D = player.minion
	m.rotation.y = 0.0
	m._fidget_timer = INF
	m._hop_timer = INF   # (as it walks it hops now and then: not in here)
	m.life = 1000.0
	m.global_position = at + Vector3.UP * 0.02   # (it comes on the ground below)
	return m


func _run() -> void:
	await frames(5)
	var only := []
	var parts := [0, 1]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
		if a.begins_with("--part="):   # (0/3: the first third of the balls, to do them side by side)
			parts = Array(a.trim_prefix("--part=").split("/")).map(func(n: String) -> int: return int(n))
		if a.begins_with("--balls="):
			balls = Array(a.trim_prefix("--balls=").split(","))
	if balls.is_empty():
		balls = PropLib.TYPES.keys().filter(func(t: String) -> bool: return Bounce.bounces(t) and not "@" in t and not "!" in t)
	balls = balls.filter(func(t: String) -> bool: return hash(t) % parts[1] == parts[0])
	for part: Array in [["law", _the_law], ["dropped", _dropped], ["shoved", _shoved], ["ledge", _off_a_ledge], ["ceiling", _under_a_ceiling], ["slope", _down_a_slope],
			["jumps", _jumps], ["steers", _steers], ["ctrl", _lands_dead], ["keys", _takes_over], ["buffer", _jump_in_time], ["rules", _by_the_rules]]:
		if only.is_empty() or part[0] in only:
			await part[1].call()
	check(others_off < 0.002, "everybody else is shown how each of these lies just as he sees himself (at most %.4f off)" % others_off)
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# How high the foot of each is, step by step.
func feet(way: Array, t: String) -> Array:
	return way.map(func(xf: Transform3D) -> float: return xf.origin.y - PropLib.height(t) * 0.5)


# How high each bounce goes (m), after the first touch. `floor_y`: a number, or how high the floor is at each step.
func bounces(ys: Array, floor_y: Variant = 0.0) -> Array:
	var out := []
	var top := 0.0
	var down := false
	for i in ys.size():
		var y: float = ys[i] - (floor_y[i] if floor_y is Array else floor_y)
		if y <= TOUCH:
			if top > TOUCH and down:
				out.append(top)
			top = 0.0
			down = true
		else:
			top = maxf(top, y)
	return out


func cm(tops: Array) -> String:
	return "[%s]" % ", ".join(tops.map(func(h: float) -> String: return "%.0f" % (h * 100.0)))


# The furthest apart two of them ever are in height (and along the floor), one of them up to `late` steps after the other: nobody sees which began first.
func differ(a: Array, b: Array, late := 2) -> Array:
	var best := [INF, INF]
	for lag in range(-late, late + 1):
		var high := 0.0
		var flat := 0.0
		for i in range(maxi(lag, 0), a.size() + mini(lag, 0)):
			var d: Vector3 = (a[i].origin - a[0].origin) - (b[i - lag].origin - b[0].origin)
			high = maxf(high, absf(d.y))
			flat = maxf(flat, Vector2(d.x, d.z).length())
		if high + flat < best[0] + best[1]:
			best = [high, flat]
	return best


# All four of them at `at`, each in its lane; the real one is told nothing about which prop it is, so that a light one goes off the same way as the others.
func four(t: String, at: Vector3, up := 0.0) -> Array:
	await hide_as(t, at + Vector3(0, 0, LANES[2]))   # (the decoy is theirs: they go first)
	var r := real(t, at + Vector3(0, up, LANES[0]))
	Knock.on(main, r, -1).set_physics_process(false)
	var them := [r, bot(t, at + Vector3(0, up, LANES[1])), player, decoy(t, at + Vector3(0, up, LANES[3]))]
	if up == 0.0:
		await frames(20)
	else:
		them[3].global_position.y = at.y + up
	return them


func shove_all(them: Array, push: Vector3) -> void:
	for n: Node3D in them:
		main.bump(n, push, null)


func let_fall(them: Array) -> void:
	them[0].get_node("Knock").hit(Vector3.ZERO)
	main._send_off(them[1], Vector3.ZERO)


# Do the other three go as the real one did?
func all_alike(what: String, t: String, ways: Array, high := 0.02, flat := 0.03, late := 2) -> void:
	var off := []
	var ok := true
	for j in range(1, ways.size()):
		var d := differ(ways[0], ways[j], late)
		off.append("%s %.0f mm in height, %.0f along the floor" % [WHO[j], d[0] * 1000.0, d[1] * 1000.0])
		ok = ok and d[0] < high and d[1] < flat
	check(ok, "%s %s: all four go alike (at most off: %s)" % [t, what, "; ".join(off)])


# Is every bounce lower than the last, by the share its kind keeps?
func by_the_law(what: String, t: String, tops: Array, least := 2) -> void:
	var share := pow(float(Bounce.of(t)["keeps"]), 2.0)
	var ok := tops.size() >= least
	for i in range(1, tops.size()):
		ok = ok and tops[i] < tops[i - 1]
		if tops[i] > SEEN and Bounce.lands(t, 0.0, tops[i - 1]) < float(Bounce.of(t)["most"]) - 0.01:
			ok = ok and absf(tops[i] - tops[i - 1] * share) < 0.006 + tops[i] * 0.03
	check(ok, "%s %s: each bounce is %.0f %% as high as the last (%s cm)" % [t, what, share * 100.0, cm(tops)])


func lies(way: Array, last := 30) -> bool:
	return way.slice(-last).all(func(xf: Transform3D) -> bool: return xf.origin.distance_to(way[-1].origin) < 0.002)


# ---------------------------------------------------------------- the table itself

func _the_law() -> void:
	for t: String in balls:
		var k := Bounce.of(t)
		check(k["keeps"] > 0.0 and k["keeps"] < 1.0 and k["grip"] <= 1.0 and k["wall"] < 1.0 and k["pull"] > 0.0 and Bounce.height(t, 2.0) < 2.0,
				"%s loses some at every touch (from 2 m it comes up %.0f cm)" % [t, Bounce.height(t, 2.0) * 100.0])
	for t: String in ["pumpkin", "snowball_bare", "disco_ball", "crate"]:
		check(not Bounce.bounces(t), "%s is no ball that bounces" % t)


# ---------------------------------------------------------------- all four, side by side

func _dropped() -> void:
	await start({"size": 60, "pieces": []})
	for t: String in balls:
		var them: Array = await four(t, Vector3(-12, 0, 0), 2.0)
		player.global_position.y = 2.0
		player.velocity = Vector3.ZERO
		let_fall(them)
		var ways: Array = await watch(them, 600)
		for j in 4:
			var ys := feet(ways[j], t)
			if j == 0 or t != "sport_shuttlecock":
				by_the_law("dropped 2 m, %s" % WHO[j], t, bounces(ys), 3 if t != "sport_shuttlecock" else 1)
			check(ys.min() > -0.005 and lies(ways[j]) and absf(ys[-1]) < 0.01, "...it never sinks into the floor (%.0f mm) and ends lying on it (%.1f s)" % [ys.min() * 1000.0, sum_up(ways[j])[2]])
		all_alike("dropped 2 m", t, ways)
		await clear(them)


func _shoved() -> void:
	await start({"size": 60, "pieces": []})
	for t: String in balls:
		for v: float in PUSHES:
			var them: Array = await four(t, Vector3(-24, 0, 0))
			var watching := watch.bind(them, 660)
			shove_all(them, Vector3(v, 0, 0))
			var ways: Array = await watching.call()
			all_alike("shoved at %.1f" % v, t, ways, 0.02, 0.05, 0)
			var tops := bounces([0.0] + feet(ways[0], t))
			by_the_law("shoved at %.1f" % v, t, tops, 3 if t != "sport_shuttlecock" else 1)
			check(ways.all(func(w: Array) -> bool: return lies(w, 20)), "...and all of them lie still in the end (%s s; %.1f m away)" % [", ".join(ways.map(func(w: Array) -> String: return "%.1f" % sum_up(w)[2])), sum_up(ways[0])[0]])
			await clear(them)


# They roll or walk off something 1.5 m up, and nobody presses a key any more. The real one goes over at the same speed.
func _off_a_ledge() -> void:
	await start({"size": 60, "pieces": [block(Vector3(-16, LEDGE * 0.5, 0), Vector3(12, LEDGE, 40))]})   # (its edge at x -10)
	for t: String in balls:
		await hide_as(t, Vector3(-13, LEDGE, LANES[2]))
		player.test_input = {"dir": Vector2(1, 0)}
		for i in 200:
			await physics_frame
			if not player.is_on_floor():
				break
		player.test_input = {}
		for i in 30:   # (a moment on, the ball's own code has them)
			if player.goes_with_a_shove():
				break
			await physics_frame
		var r := real(t, player.global_position + Vector3(0, 0, LANES[0] - LANES[2]))
		var k := Knock.on(main, r, -1)
		k.hit(Vector3.ZERO)
		k.vel = player._shove.speed() if player.goes_with_a_shove() else player.velocity
		var went: Vector3 = k.vel
		var ways: Array = await watch([r, player], 660)
		var off := differ(ways[0], ways[1], 3)
		check(off[0] < 0.03 and off[1] < 0.1, "%s off a ledge of %.1f m at %.1f m/s: a player goes on as the real one does (%.0f mm off in height, %.0f along the floor)" % [t, LEDGE, went.length(), off[0] * 1000.0, off[1] * 1000.0])
		by_the_law("off a ledge", t, bounces(feet(ways[1], t)), 3 if t != "sport_shuttlecock" else 1)
		check(lies(ways[1]) and absf(feet(ways[1], t)[-1]) < 0.01, "...and lies still in the end, %.1f m on" % sum_up(ways[1])[0])
		await clear([r, player])
	# a decoy that is sent off it walks on, and bounces as it goes
	for t: String in balls:
		await hide_as("crate", Vector3(-20, LEDGE, 18))
		var m := decoy(t, Vector3(-12, LEDGE, 0))
		await frames(20)
		m.walk_to(Vector3(6, 0, 0))
		var ys := feet((await watch([m], 400))[0], t)
		var tops := bounces(ys)
		var falls := true
		for i in range(1, tops.size()):
			falls = falls and tops[i] < tops[i - 1]
		check(tops.size() > 0 and tops[0] > Bounce.height(t, LEDGE) * 0.85 and tops[0] < Bounce.height(t, LEDGE) * 1.1 + 0.01 and falls and m.global_position.distance_to(Vector3(6, 0, 0)) < 4.0,
				"%s, a decoy sent off the ledge bounces as it walks on, lower each time (%s cm), and gets there (%.2f m off)" % [t, cm(tops), m.global_position.distance_to(Vector3(6, 0, 0))])
		# sent only just over the edge, it is there in mid-air: down it comes and stays
		m.global_position = Vector3(-12, LEDGE + 0.02, 0)
		await frames(20)
		m.walk_to(Vector3(-8.8, 0, 0))
		var way: Array = (await watch([m], 700))[0]
		var back := 0.0
		for i in range(1, way.size()):
			back = maxf(back, way[i - 1].origin.x - way[i].origin.x)
		tops = bounces(feet(way, t))
		check(tops.is_empty() and lies(way) and back < 0.002 and way[-1].origin.x < -8.8 + 5.5, "...and one sent just over the edge comes down and stays about there (%.1f m past it), and never turns back" % (way[-1].origin.x + 8.8))
		# knocked off it, it goes on as the ball it is
		m.global_position = Vector3(-10.4, LEDGE + 0.02, 0)
		await frames(20)
		main.bump(m, Vector3(3, 0, 0), null)
		way = (await watch([m], 660))[0]
		tops = bounces(feet(way, t))
		check(tops.size() > (2 if t != "sport_shuttlecock" else 0) and lies(way, 20), "...and one shoved off it bounces and rolls on (%s cm, %.1f m)" % [cm(tops), way[-1].origin.x + 10.4])
		m.queue_free()
		await clear([player])


# Under something low, a table say: it doesn't go up through it.
func _under_a_ceiling() -> void:
	for t: String in balls.filter(func(b: String) -> bool: return PropLib.TYPES[b].get("round", false)):   # (a shuttlecock goes over on its side)
		var gap := 0.1
		var under := PropLib.height(t) + gap
		await start({"size": 60, "pieces": [block(Vector3(0, under + 0.15, 0), Vector3(50, 0.3, 40))]})
		var them: Array = await four(t, Vector3(-20, 0, 0))
		var watching := watch.bind(them, 660)
		shove_all(them, Vector3(8.3, 0, 0))
		var ways: Array = await watching.call()
		var tops := ways.map(func(w: Array) -> float: return feet(w, t).max())
		check(tops.all(func(y: float) -> bool: return y < gap + 0.005) and tops[0] > gap * 0.5, "%s shoved under something %.0f cm over it: none goes up into it (%s cm at most)" % [t, gap * 100.0, ", ".join(tops.map(func(y: float) -> String: return "%.1f" % (y * 100.0)))])
		all_alike("shoved under something low", t, ways, 0.03, 0.12, 0)
		await clear(them)
		# a jump under it
		await hide_as(t, Vector3(-20, 0, LANES[2]))
		await _press_jump()
		var ys := feet((await watch([player], 240))[0], t)
		check(ys.max() < gap + 0.03 and ys.min() > -0.005 and absf(ys[-1]) < 0.01, "...a jump under it neither (%.1f cm)" % (ys.max() * 100.0))
		await clear([player])


func _down_a_slope() -> void:
	await start({"size": 60, "pieces": [{"type": "block", "pos": [-10, -0.4, 0], "size": [20, 2, 50], "rot": [0, 0, -10]}]})   # (down toward +x, 10 degrees, onto the flat)
	for t: String in balls:
		var top: Vector3 = main.ground_below(Vector3(-15, 12, 0))
		var them: Array = await four(t, top)
		var watching := watch.bind(them, 660)
		shove_all(them, Vector3(5.2, 0, 0))
		var ways: Array = await watching.call()
		var low := []
		for w: Array in ways:
			var least := INF
			for i in range(0, w.size(), 3):
				var p: Vector3 = w[i].origin
				least = minf(least, p.y - PropLib.height(t) * 0.5 - _floor_at(p, them))
			low.append(least)
		check(low.all(func(y: float) -> bool: return y > -0.04), "%s shoved down a slope: none goes into it (%s mm at the most)" % [t, ", ".join(low.map(func(y: float) -> String: return "%.0f" % (-y * 1000.0)))])
		var ends := ways.map(func(w: Array) -> float: return w[-1].origin.x - w[0].origin.x)
		check(ends.all(func(x: float) -> bool: return x > 3.0 and absf(x - ends[0]) < 0.3) and ways.all(func(w: Array) -> bool: return lies(w, 20)), "...all of them go down it, as far (%s m), and lie still" % ", ".join(ends.map(func(x: float) -> String: return "%.2f" % x)))
		await clear(them)


func _floor_at(p: Vector3, them: Array) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 12, p.z), Vector3(p.x, -5, p.z), 1)
	q.exclude = them.map(func(n: Node) -> RID: return n.get_rid())
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"].y if not hit.is_empty() else -50.0


# ---------------------------------------------------------------- what only a player does

func _press_jump(with := {}) -> void:
	var held: Dictionary = with.duplicate()
	held["jump"] = true
	player.test_input = held
	await physics_frame
	await physics_frame
	player.test_input = with


# From the top of a jump they come down and bounce as the real one does from there.
func _jumps() -> void:
	await start({"size": 60, "pieces": []})
	for t: String in balls:
		await hide_as(t, Vector3(-12, 0, LANES[2]))
		await _press_jump()
		for i in 120:
			await physics_frame
			if player.velocity.y <= 0.0:
				break
		var top: float = player.global_position.y
		var r := real(t, Vector3(-12, top, LANES[0]))
		var k := Knock.on(main, r, -1)
		k.hit(Vector3.ZERO)
		k.vel = player.velocity
		var ways: Array = await watch([r, player], 600)
		var off := differ(ways[0], ways[1], 3)
		check(top > 0.5 and off[0] < 0.03 and off[1] < 0.02, "%s, a player's jump (%.0f cm): down and up again as the real one from there (%.0f mm off)" % [t, top * 100.0, off[0] * 1000.0])
		by_the_law("after a jump", t, bounces(feet(ways[1], t)), 2 if t != "sport_shuttlecock" else 1)
		check(lies(ways[1]), "...and lies still in the end (%.1f s)" % sum_up(ways[1])[2])
		await clear([r, player])


# With a key held all the while: the same heights, and they go where they like.
func _steers() -> void:
	await start({"size": 60, "pieces": []})
	for t: String in balls:
		await hide_as(t, Vector3(-24, 0, 0))
		await _press_jump({"dir": Vector2(1, 0)})
		var ways: Array = await watch([player], 260)
		by_the_law("steered after a jump", t, bounces(feet(ways[0], t)), 2 if t != "sport_shuttlecock" else 1)
		var went: float = player.global_position.x + 24.0
		check(went > 6.0 and absf(feet(ways[0], t)[-1]) < 0.01, "...and gets along meanwhile (%.1f m in %.1f s)" % [went, 260 / 60.0])
		await clear([player])


# Ctrl held: down it comes and stays there, however high it fell from.
func _lands_dead() -> void:
	await start({"size": 60, "pieces": []})
	for t: String in balls:
		await hide_as(t, Vector3(-12, 0, 0))
		player.test_input = {"sneak": true}
		player.global_position.y = 2.0
		player.velocity = Vector3.ZERO
		var tops := bounces(feet((await watch([player], 200))[0], t))
		check(tops.is_empty() and player.is_on_floor(), "%s with Ctrl held lands dead (%s cm)" % [t, cm(tops)])
		player.test_input = {}
		# pressed in the middle of it: the next touch is the last
		player.global_position.y = 2.0
		player.velocity = Vector3.ZERO
		while player.global_position.y > 0.02:
			await physics_frame
		await frames(8)
		player.test_input = {"sneak": true}
		tops = bounces(feet((await watch([player], 200))[0], t))
		check(tops.is_empty() and player.is_on_floor(), "...and pressed after the first touch, the next one is the last (%s cm)" % cm(tops))
		await clear([player])


# Bouncing on by itself, any key and they are on their own way at once, from where they are and at the speed they had.
func _takes_over() -> void:
	await start({"size": 60, "pieces": []})
	for t: String in balls:
		await hide_as(t, Vector3(0, 0, 0))
		player.global_position.y = 2.0
		player.velocity = Vector3.ZERO
		await frames(10)
		while not (player.velocity.y > 0.5 and player.global_position.y > 0.05) and player.goes_with_a_shove():   # (up again after its first touch)
			await physics_frame
		var by_itself: bool = player.goes_with_a_shove()
		var rises: float = player.velocity.y
		var at: Vector3 = player.global_position
		player.test_input = {"dir": Vector2(1, 0)}
		await physics_frame
		await physics_frame
		var free: bool = not player.goes_with_a_shove()
		var last: Vector3 = player.global_position
		var jolt := 0.0
		for i in 20:
			await physics_frame
			jolt = maxf(jolt, player.global_position.distance_to(last))
			last = player.global_position
		check(by_itself and free and player.global_position.x > at.x + 0.4 and jolt < 0.3, "%s bouncing on by itself: a key, and they steer at once (rising at %.1f m/s; %.2f m aside in a third of a second, never more than %.2f m a step)" % [t, rises, player.global_position.x - at.x, jolt])
		await clear([player])
		# in the air a jump is no second one
		await hide_as(t, Vector3(0, 0, 0))
		player.global_position.y = 3.0
		player.velocity = Vector3.ZERO
		await frames(15)
		at = player.global_position
		await _press_jump()
		var top := -INF
		for i in 12:
			await physics_frame
			top = maxf(top, player.global_position.y)
		check(top <= at.y, "...a jump pressed high up in the air gets them no higher")
		await clear([player])


# A jump pressed a little before the ball is down counts at that touch: as high as any, and no higher.
func _jump_in_time() -> void:
	await start({"size": 60, "pieces": []})
	for t: String in balls:
		await hide_as(t, Vector3(0, 0, 0))
		await _press_jump()
		var usual := 0.0
		for i in 200:
			await physics_frame
			usual = maxf(usual, player.global_position.y)
		var got := []
		for early: float in [0.05, 0.2]:
			await hide_as(t, Vector3(0, 0, 0))
			player.global_position.y = 2.0
			player.velocity = Vector3.ZERO
			await frames(4)
			while not (player.velocity.y > 0.0 and player.global_position.y > TOUCH):   # (the first touch, and up again)
				await physics_frame
				if player.is_on_floor():
					break
			var comes_down := 2.0 * maxf(player.velocity.y, 0.0) / Bounce.pull(t)
			if comes_down < early + 0.05:
				continue
			await frames(maxi(roundi((comes_down - early) * 60.0) - 1, 1))
			await _press_jump()
			while player.global_position.y > 0.03:
				await physics_frame
			var top := 0.0
			for i in 60:
				await physics_frame
				top = maxf(top, player.global_position.y)
			got.append([early, top])
		check(got.all(func(g: Array) -> bool: return absf(g[1] - usual) < 0.06 or g[1] > usual), "%s: a jump pressed just before the ball is down counts (%s; from a stand %.2f m)" % [t, ", ".join(got.map(func(g: Array) -> String: return "%.2f s before: %.2f m" % g)), usual])
		check(got.all(func(g: Array) -> bool: return g[1] < maxf(usual, Bounce.height(t, 2.0)) + 0.06), "...and gets them no higher than a jump, or the ball, would")
		# over and over: it never adds up
		await hide_as(t, Vector3(0, 0, 0))
		var most := 0.0
		for i in 600:
			player.test_input = {"jump": i % 4 < 2}
			await physics_frame
			most = maxf(most, player.global_position.y)
		player.test_input = {}
		check(most < usual + 0.08, "...pressed again and again it never adds up (%.2f m, one jump %.2f)" % [most, usual])
		await clear([player])


# The Custom rule "gravity" holds for all four alike.
func _by_the_rules() -> void:
	for g: float in [0.4, 2.0]:
		await start({"size": 60, "pieces": []})
		GameRules.current["gravity"] = g
		if absf(GameRules.f("gravity") - g) > 0.001:
			check(false, "(the test can't set the rule: %s)" % GameRules.f("gravity"))
			break
		for t: String in balls.filter(func(b: String) -> bool: return b in ["sport_basketball", "sport_beachball", "sport_tennis_ball"]):
			var them: Array = await four(t, Vector3(-12, 0, 0), 2.0)
			player.global_position.y = 2.0
			player.velocity = Vector3.ZERO
			let_fall(them)
			var ways: Array = await watch(them, 720)
			all_alike("dropped with gravity at %.1f" % g, t, ways, 0.03)
			await clear(them)
		GameRules.current = GameRules.standard()
