# The rest of test_honest_moves.gd (its three hosts and its lines): honest players among the things of Dec 24 and 25. Into, about
# and out of hot tubs of every size, up the umpire's chair and off it, over nets, tables, benches and the edges of courts, stretched
# ones too, through water one wades in and over water one walks on, as an angel, a demon, and things down to an apple and lower still;
# every new prop copied from as far off as the game lets one, over a line that loses the moment itself too, and possessed; E, the
# tub's button and taunts as fast as one can press them; the settings changed in mid-round; and (Dec 26) shoved into things as
# something heavy, themselves and their decoy: what they pass on is all believed. Nothing may be refused, nothing may
# count against anybody, and a demon has to be on every screen what they are on their own.
#   godot --headless --fixed-fps 60 -s res://tests/test_honest_things.gd           (ONLY=tubs,copies: those)
extends "res://tests/test_honest_moves.gd"

const PowerLinks = preload("res://scripts/power_links.gd")
const Tub = preload("res://scripts/hot_tub.gd")
const NC = preload("res://scripts/net_courts.gd")
# (the bat and the racket are lower than anything one can be: harder than it ever gets)
const TINY := ["sport_paddle_pong", "sport_racket_tennis", "sport_ball_can", "apple"]
const COPIES := [["town_grill", {}], ["town_grill", {"scale": 4.0}], ["town_bin", {}], ["beehive_hanging", {}], ["beehive_hanging", {"scale": 3.0}],
		["clock_grandfather", {}], ["clock_grandfather", {"scale": 0.5}], ["clock_coffin", {}], ["clock_school_mounted", {}], ["clock_mantel", {"scale": 2.0}], ["cutlery_fork", {"scale": 0.25}], ["med_tankard", {"scale": 0.3}],   # (Dec 26)
		["wheelie_bin", {"color": "c02020"}], ["wheelie_bin", {"color": "20a040", "scale": 2.0}], ["trash_can", {"state": 1}], ["trash_can", {"state": 2, "color": "4060c0"}]]


func _run() -> void:
	for i in 5:
		await physics_frame
	var parts := {"tubs": _tubs, "courts": _courts, "chair": _chair, "water": _water, "copies": _copies, "possess": _possess, "presses": _presses, "settings": _settings, "shoves": _shoves}
	var only := OS.get_environment("ONLY").split(",", false)
	for k: String in parts:
		if only.is_empty() or k in only:
			await parts[k].call()
	print("%d failed" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _map(pieces: Array, size := 80) -> void:
	main.load_map(MapData.clean({"size": size, "ceiling": 40, "random_props": 0, "pieces": pieces}))


func _put(at: Vector3, form := "") -> void:
	var p = main.player
	p.test_input = {"dir": Vector2.ZERO}
	if p.possessed_type != "":
		p.unpossess()
	p.velocity = Vector3.ZERO
	p.rotation = Vector3.ZERO
	p.pivot.rotation = Vector3.ZERO
	p.teleport_to(at)
	if form != "":
		p.force_possess(form)
	held = [[], [], []]
	last = p.global_position
	_moved_by_host(last)


# Off to one goal after the other, with jumps, runs, turns and stops on the way.
func _roam(goals: Array, secs: float, no_run := false) -> void:
	var p = main.player
	var to: Vector3 = goals.pick_random()
	var left := 0
	var run := false
	for i in int(secs * 60.0):
		var way: Vector3 = to - p.global_position
		if left <= 0 or Vector2(way.x, way.z).length() < 0.25:
			to = goals.pick_random()
			left = randi_range(60, 200)
			run = randf() < 0.6 and not no_run
		left -= 1
		way = to - p.global_position
		p.test_input = {"dir": Vector2(way.x, way.z).normalized(), "run": run, "jump": i % 37 < 3 or i % 400 > 340, "fly": p.role == "demon" and i % 900 > 820 and p.hatred > 30.0,
				"sneak": i % 500 > 460}
		if p.role == "angel" and i % 170 == 169 and p.use_skill(0):
			for h in hosts:
				h.grant_dash(7)
		await _tell()
	p.test_input = {}


func _clean(what: String) -> void:
	main.player.test_input = {}
	for i in 400:   # (till they stand still, and a good while after)
		await _tell()
	var bad := []
	for n in 3:
		var rec: Dictionary = hosts[n].peers[7]
		if float(rec.get("strikes", 0.0)) > 0.0 or rec["form"] != main.player.possessed_type or (rec["pos"] as Vector3).distance_to(main.player.global_position) > 0.3:
			bad.append([n, rec.get("strikes", 0.0), rec["form"], rec["pos"], main.player.global_position])
	check(bad.is_empty(), "%s: no strikes, and on every line they are what and where they are on their own screen %s" % [what, bad])
	_verdict(what)


# All round some things, as everybody in turn. `goals`: where to.
func _all_over(what: String, goals: Array, start: Vector3, secs: float, forms: Array) -> void:
	for who: String in ["angel", "demon"]:
		await _round(who)
		_watch(who)
		for form: String in ([""] if who == "angel" else forms):
			_put(start, form)
			await _roam(goals, secs)
		await _clean("%s, %s" % [what, who])


# ---------------------------------------------------------------- the places

func _tubs() -> void:
	for s: Vector3 in [Vector3(0.6, 0.6, 0.6), Vector3.ONE, Vector3(2, 1.4, 1.6), Vector3(2, 2.6, 2), Vector3(4, 4, 4)]:
		_map([{"type": "building", "kind": "hot_tub", "pos": [0, 0, 0], "size": [s.x, s.y, s.z]}])
		var d := Tub.dims(s)
		var half: Vector2 = d["half"]
		var mid := Vector3(0, 0, d["z"])
		var foot := mid + Vector3(0, 0.05, half.y + 1.0 + float(d["tread"]) * int(d["steps"]))
		var goals := [mid, mid, mid + Vector3(half.x * 0.7, 0, half.y * 0.6), mid - Vector3(half.x * 0.7, 0, half.y * 0.6), foot, foot, mid + Vector3(half.x + 1.5, 0, 0), mid - Vector3(half.x + 1.5, 0, 0), mid - Vector3(0, 0, half.y + 1.5)]
		await _all_over("a hot tub at %s" % s, goals, foot, 14.0, ["", "sport_beachball", "sport_court_bench"] + TINY)


func _courts() -> void:
	for e: Array in [["tennis_court", Vector3.ONE], ["tennis_court", Vector3(1.6, 1.8, 0.4)], ["badminton_court", Vector3(1.4, 1.0, 1.3)], ["pickle_court", Vector3(0.5, 0.6, 0.5)], ["pong_table", Vector3.ONE],
			["pong_table", Vector3(2, 1.6, 2)], ["tennis_net", Vector3(0.7, 0.7, 1)]]:
		var s: Vector3 = e[1]
		_map([{"type": "building", "kind": e[0], "pos": [0, 0, 0], "size": [s.x, s.y, s.z]}, {"type": "prop", "prop": "sport_court_bench", "pos": [3, 0.3, 2.2]}, {"type": "prop", "prop": "crate", "pos": [-2.2, 0.3, -1.5]}])
		var goals := [Vector3(0, 0, 1.0), Vector3(0, 0, -1.0), Vector3(1.5, 0, 2), Vector3(-1.5, 0, -2), Vector3(3, 0, 2.2), Vector3(0.3, 0, 0)]
		if NC.is_court(e[0]):   # (over its edges, all round)
			var h: Vector2 = NC.dims(e[0], s)["half"]
			for at: Vector2 in [Vector2(1, 0.2), Vector2(-1, -0.2), Vector2(0.3, 1), Vector2(-0.3, -1), Vector2(1, 1)]:
				goals += [Vector3(at.x * h.x * 1.0, 0, at.y * h.y), Vector3(at.x * (h.x + 1.2), 0, at.y * (h.y + 1.2))]
		await _all_over("%s at %s" % [e[0], s], goals, Vector3(1, 0.6, 3.5), 12.0, ["", "sport_tennis_ball", "sport_shuttlecock", "sport_racket_bag"] + TINY)


func _chair() -> void:
	for s: float in [1.0, 1.6]:
		_map([{"type": "building", "kind": "umpire_chair", "pos": [0, 0, 0], "size": [s, s, s]}])
		for who: String in ["angel", "demon"]:
			await _round(who)
			_watch(who)
			var p = main.player
			var ups_there := 0
			for go in 8:
				_put(Vector3(randf_range(-0.1, 0.1), 0.05, 1.6 * s + 0.6))
				for i in 260:
					p.test_input = {"dir": Vector2(0, -1), "run": go % 2 == 1}
					await _tell()
					if p.global_position.y > 1.5 * s and not p.is_climbing():
						ups_there += 1
						break
				for i in 25:
					p.test_input = {"dir": Vector2.ZERO}
					await _tell()
				var off := Vector2.from_angle(TAU * go / 8.0)
				for i in 80:
					p.test_input = {"dir": off, "run": true, "jump": i < 3}
					await _tell()
			check(ups_there >= 6, "the umpire's chair at %.1f, %s: up it %d times of 8" % [s, who, ups_there])
			await _clean("...and jumping off it every way")


func _water() -> void:
	for deep: float in [0.4, 1.6, 2.5]:
		for wade: bool in [true, false]:
			_map([{"type": "water", "pos": [0, 0.03, 0], "size": [10, 0.06, 10], "depth": deep, "wade": wade}, {"type": "block", "pos": [7, deep * 0.5, 0], "size": [4, deep, 4]}])
			var goals := [Vector3.ZERO, Vector3(3, 0, 2), Vector3(-3, 0, -2), Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, 7), Vector3(4.6, 0, 0)]
			await _all_over("water %.1f m deep, %s" % [deep, "waded in" if wade else "walked on"], goals, Vector3(7, deep + 0.1, 0), 12.0, ["", "sport_beachball", "town_grill", "sport_paddle_pong"])


# ---------------------------------------------------------------- the props

func _aim_at(at: Vector3) -> void:
	var p = main.player
	p.rotation = Vector3.ZERO
	for i in 2:   # (turned about the point the camera hangs from)
		var way: Vector3 = (at - p.pivot.global_position).normalized()
		p.pivot.rotation = Vector3(clampf(asin(way.y), p.LOOK_DOWN, p.LOOK_UP), atan2(-way.x, -way.z), 0)
		await _tell()


func _copies() -> void:
	any_copy = false
	var list := COPIES.duplicate()
	for id: String in PropLib.TYPES.keys():
		if id.begins_with("sport_") and not "@" in id and not "^" in id and not "#" in id and not "!" in id and not PropLib.is_small(id):   # (the bats and rackets are scenery)
			list.append([id, {}])
	var refused := []
	var furthest := [0.0, ""]
	for e: Array in list:
		for how: String in ["over there", "up there", "down there"]:
			var tall: float = PropLib.TYPES[e[0]].get("size", Vector3.UP).y
			var at := Vector3(0, 0, -20) if how != "up there" else Vector3(0, 14, -20)
			var piece := {"type": "prop", "prop": e[0], "pos": [at.x, at.y, at.z], "fixed": how == "up there"}
			piece.merge(e[1])
			var pieces := [piece]
			if how == "down there":
				pieces.append({"type": "block", "pos": [0, 20, -20], "size": [0.1, 0.1, 0.1]})
			_map(pieces)
			await _round("demon")
			_watch("demon")
			var p = main.player
			var q: Node3D = main.props[0]
			var type := str(q.get_meta("prop_type"))
			var box := PropLib.dims(type)
			var mid: Vector3 = q.global_position + Vector3.UP * box.y * 0.5
			# as far off as it goes: a step nearer till the crosshair has it
			var got := false
			var reach := 26.0
			while reach > 1.0 and not got:
				reach -= 0.25
				var feet := mid + Vector3(0, 0, reach)
				feet.y = 0.05
				if how == "up there":      # (from right below: hung higher rather than stood nearer)
					feet = Vector3(mid.x + 0.3, mid.y - reach, mid.z + 0.3)
				elif how == "down there":
					feet = Vector3(mid.x + 0.3, mid.y + reach, mid.z + 0.3)
				p.velocity = Vector3.ZERO
				p.test_input = {"dir": Vector2.ZERO}
				p.global_position = feet
				p.rotation = Vector3.ZERO
				var way: Vector3 = (mid - p.pivot.global_position).normalized()
				p.pivot.rotation = Vector3(clampf(asin(way.y), p.LOOK_DOWN, p.LOOK_UP), atan2(-way.x, -way.z), 0)
				p.pivot.force_update_transform()
				p.spring.spring_length = p.THIRD_PERSON_DISTANCE
				p.camera.global_position = p.pivot.global_position + p.pivot.global_transform.basis.z * p.THIRD_PERSON_DISTANCE
				var hit: Dictionary = p._aim_prop(p.spring.spring_length + p.POSSESS_REACH)
				got = not hit.is_empty() and hit["collider"] == q
			if not got:
				refused.append("%s, %s: never in reach" % [type, how])
				_verdict("%s, %s" % [type, how])
				continue
			if reach > float(furthest[0]):
				furthest = [reach, "%s, %s" % [type, how]]
			last = p.global_position
			_moved_by_host(last)
			held = [[], [], []]
			clock += 5.0
			p.force_possess(type)
			if p.possessed_type != type:
				refused.append("%s, %s: no room" % [type, how])
			# off at a run, and the bad line says nothing for the first half second
			blocked = clock + 0.5
			for i in 90:
				p.test_input = {"dir": Vector2(0, 1), "run": true}
				await _tell()
			p.test_input = {}
			for i in 30:
				await _tell()
			for n in 3:
				if hosts[n].peers[7]["form"] != type or not hosts[n].cheat_log.is_empty():
					refused.append("%s, %s, %.1f m off, line %d: a %s there %s" % [type, how, reach, n, hosts[n].peers[7]["form"], hosts[n].cheat_log.slice(0, 2)])
				hosts[n]._clear_remotes()
				hosts[n].free()
			hosts = []
	check(refused.is_empty(), "%d props copied from as far off as one can aim, level, from below and from above (at most %.1f m: %s): all of them believed %s" % [list.size(), furthest[0], furthest[1], refused])
	any_copy = true


func _possess() -> void:
	any_copy = false
	var bad := []
	for e: Array in COPIES + [["sport_court_bench", {}], ["sport_ball_machine", {}]]:
		for fixed: bool in [false, true]:
			var piece := {"type": "prop", "prop": e[0], "pos": [0, 3.0 if e[0] == "beehive_hanging" else 0.0, -6], "fixed": fixed}
			piece.merge(e[1])
			_map([piece])
			await _round("demon")
			_watch("demon")
			var p = main.player
			var q: Node3D = main.props[0]
			var type := str(q.get_meta("prop_type"))
			_put(Vector3(0, 0.05, -1))
			for i in 30:
				await _tell()
			main._authority_possess(p, 0, 0)
			main._possessions[7] = 0
			for h in hosts:
				h.tell_possessed(7, type, q.global_position, q.rotation.y, 0)
			held = [[], [], []]
			last = p.global_position
			for i in 200:   # (a hive that is fixed hangs there till it lets go)
				await _tell()
			for i in 300:
				p.test_input = {"dir": Vector2(0, 1).rotated(i * 0.01), "run": i % 200 < 120, "jump": i % 60 < 3}
				await _tell()
			p.test_input = {}
			for i in 40:
				await _tell()
			for n in 3:
				if p.possessed_type != type or hosts[n].peers[7]["form"] != type or not hosts[n].cheat_log.is_empty():
					bad.append("%s, line %d: %s %s" % [type, n, hosts[n].peers[7]["form"], hosts[n].cheat_log.slice(0, 2)])
				hosts[n]._clear_remotes()
				hosts[n].free()
			hosts = []
			main._possessions.erase(7)
	check(bad.is_empty(), "the new props possessed, loose and fixed, the hive as it hangs, and run off with: nothing refused %s" % [bad])
	any_copy = true


# ---------------------------------------------------------------- shoved (Dec 26)

const SENDS := [0.02, 0.09, 0.22]     # s: how long the host's word takes to them, and theirs to the host, over each of the lines

# As one thing or another among crates: shoved this way and that, now and then a second time while they still go, and what they slide into they
# shove, as their game says. Each host knows only its own shove: does it give that thing all they say? (It gives it to a crate of its own, that
# nobody sees.) Then their decoy: shoved the same way, and walking into things by itself.
func _shoves() -> void:
	_map([], 60)
	await _round("demon")
	_watch("demon")
	var p = main.player
	var said := []                 # [when, whose, the thing, how hard, where that stood]
	p.bumped.disconnect(main._on_player_bumped)   # (the crates stay where they are: one that flew off and came back would be a shove no host knows of)
	p.bumped.connect(func(thing: Node, push: Vector3) -> void: said.append([clock, p, thing, push, thing.global_position]))
	for decoy: bool in [false, true]:
		for knock: float in [1.0, 3.0]:
			main.GameRules.current = main.GameRules.clean({"knock": knock})
			var cut := []
			var given := 0
			var hard := 0
			var hardest := 0.0
			for go in 25:
				var form: String = ["restaurant/fridge_B", "restaurant/oven", "hay", "crate", "barrel"][go % 5]
				_put(Vector3(0, 0.05, 0) if not decoy else Vector3(12, 0.05, 0), form if not decoy else "")
				var who: Node3D = p
				if decoy:
					main._spawn_my_minion(Vector3(0, 0.05, 0), PropLib.type_names().find(form))
					who = p.minion
					who._fidget_timer = INF
					who.life = 1000.0
					who.bumped.disconnect(main._on_minion_bumped)
					who.bumped.connect(func(thing: Node, push: Vector3) -> void: said.append([clock, who, thing, push, thing.global_position]))
				var recs := []
				for h in hosts:
					if decoy:
						h.minions[7] = {"pos": who.global_position, "yaw": 0.0, "form": form, "role": "demon", "ride_at": -1.0, "hp": 100.0, "until": INF, "last_time": h.clock, "pushed": 0.0, "pushed_until": 0.0}
						h._new_body(h.minions[7])
						h._get_or_make_remote(h.minions[7]["eid"]).collision_layer = 0
					recs.append(h.minions[7] if decoy else h.peers[7])
				var things := _crates(6, PropLib.half_width(form) + 0.6) + _crates(9, PropLib.half_width(form) + 1.9)   # (only now: they need room to change)
				for i in 20:
					await _tell()
				for r: Dictionary in recs:
					r.erase("sent")
				said.clear()
				# (when, how hard; the last kind of go is a decoy that nobody shoves: it walks)
				var walks := decoy and go % 3 == 2
				var shoves := []
				if walks:
					who.walk_to((things[go % 6] as Node3D).global_position.normalized() * 20.0)
				else:
					var way: Vector3 = (things[go % 6] as Node3D).global_position.normalized().rotated(Vector3.UP, randf_range(-0.3, 0.3))
					shoves.append([0.3, way * randf_range(8.3, 10.0) * PropLib.angel_shove(form)])
					if go % 2 == 1:   # (whoever ran into them runs on into them)
						shoves.append([0.3 + randf_range(0.35, 0.6), way.rotated(Vector3.UP, randf_range(-0.6, 0.6)) * randf_range(8.3, 10.0) * PropLib.angel_shove(form)])
				var from := clock
				var told := shoves.map(func(_s: Array) -> Array: return [false, false, false, false])
				var heard := [0, 0, 0]
				var asked := {}   # the thing -> when they last shoved it by walking into it
				who._bump_ready.clear()
				while clock < from + 3.4:
					await _tell()
					_by_our_clock(who._bump_ready, things, asked)
					for i in shoves.size():
						for n in 4:   # (each host so long before their game hears of it)
							if not told[i][n] and clock >= from + shoves[i][0] + SENDS[-1] - (SENDS[n] if n < 3 else 0.0):
								told[i][n] = true
								if n == 3:
									who.shove(shoves[i][1])
								elif decoy:
									hosts[n].shove_minion(hosts[n].remotes[recs[n]["eid"]], shoves[i][1])
								else:
									hosts[n].shove_node(hosts[n].remotes[recs[n]["eid"]], shoves[i][1])
					for n in 3:
						if decoy and tick % 2 == 0:
							recs[n]["pos"] = who.global_position
						while heard[n] < said.size() and clock >= said[heard[n]][0] + SENDS[n]:
							var s: Array = said[heard[n]]
							heard[n] += 1
							if s[1] != who or not s[2] in things:
								continue
							var claim: Vector3 = (s[3] as Vector3).limit_length(30.0)
							var got := _given(hosts[n], s[2], s[4], claim, decoy)
							given += 1
							hard += int(claim.length() > 10.0)
							hardest = maxf(hardest, claim.length())
							if got < claim.length() - 0.05:
								cut.append("%s, line %d, %.2f s after, says %.1f, gets %.1f (it was asked for %d times)" % [form, n, s[0] - from - (shoves[0][0] + SENDS[-1] if not walks else 0.0), claim.length(), got, said.filter(func(o: Array) -> bool: return o[2] == s[2]).size()])
				if decoy:
					for h in hosts:
						h._remove_remote(h.minions[7]["eid"])
						h.minions.erase(7)
					who.queue_free()
					p.minion = null
				for t: PhysicsBody3D in things:
					p.remove_collision_exception_with(t)   # (else the engine complains of it at every step)
					t.queue_free()
				await _tell()
			var what := "%s, the rule for shoves x %.0f" % ["their decoy" if decoy else "a demon who joined", knock]
			check(given > 24 and hard > (9 if knock > 1.0 else -1), "%s: slides into crates %d times, %d of them harder than anybody runs into one (%.1f at most)" % [what, given / 3, hard / 3, hardest])
			check(cut.is_empty(), "...and each gets all of it, whichever the line (%d cut) %s" % [cut.size(), cut.slice(0, 8)])
	main.GameRules.current = main.GameRules.clean({})
	p.bumped.connect(main._on_player_bumped)
	await _clean("shoved about as something heavy, and their decoy")


# Whoever walks into something shoves it again 0.35 s later at the soonest, by the real clock; the hosts take the next one after 0.3 s, by the test's.
# On a PC that stalled for a moment they asked again too soon, which no real host would ever see (Dec 28). So this goes by the test's clock too.
# (Asked of the things that stand there, not of all that is noted: some of that is long gone, and a walk through it never came to an end.)
func _by_our_clock(ready: Dictionary, things: Array, asked: Dictionary) -> void:
	for thing: Node in things:
		if not ready.has(thing):
			continue
		if float(ready[thing]) != 0.0 and ready[thing] != INF:   # (the game has just written it down)
			asked[thing] = clock
			ready[thing] = INF
		elif ready[thing] == INF and clock >= asked.get(thing, -INF) + 0.35:
			ready[thing] = 0.0


# So many crates about the middle, that far from it or a little more.
func _crates(n: int, away: float) -> Array:
	var out := []
	for i in n:
		main._spawn_prop("crate", Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + randf() * 0.4) / n) * (away + randf() * 0.3), Vector3(0.0, randf() * TAU, 0.0))
		out.append(main.props[-1])
	return out


# How hard does this host shove that crate, when their game says so? (It stands there yet: it only goes once the host says so.)
func _given(h: Node, thing: Node3D, at: Vector3, push: Vector3, decoy: bool) -> float:
	var i := int(thing.get_meta("prop_index"))
	main._spawn_prop("crate", at, Vector3.ZERO)
	var its: StaticBody3D = main.props[-1]
	its.collision_layer = 0
	main.props.pop_back()
	main.props[i] = its
	its.set_meta("prop_index", i)
	h._bump(7, i, -1, push, decoy)
	var k: Node = its.get_node_or_null("Knock")
	var got: float = (k.vel as Vector3).length() * PropLib.shove_mass("crate") / main.GameRules.f("knock") if k else 0.0
	main.props[i] = thing
	its.free()
	return got


# ---------------------------------------------------------------- the keys

func _presses() -> void:
	_map([{"type": "building", "kind": "hot_tub", "pos": [0, 0, 0]}])
	for form: String in ["", "town_grill", "town_bin", "beehive_hanging", "trash_can", "beehive", "sport_ball_machine", "sport_shuttlecock"]:
		await _round("demon")
		_watch("demon")
		var p = main.player
		var tub: Node3D = main.world_root.find_children("*", "Node3D", true, false).filter(func(n): return n is Tub.Tub)[0]
		var key: Vector3 = Tub.button(tub).key()
		_put(Tub.button(tub).global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 1.0), form)
		var said := [0, 0]
		var on_e := func(n: int) -> void:
			said[0] += 1
			for h in hosts:
				h.c_animate(n)
		var on_taunt := func(t: String) -> void:
			said[1] += 1
			for h in hosts:
				h.c_taunt(t)
		p.animate_pressed.connect(on_e)
		p.taunted.connect(on_taunt)
		for i in 900:   # (every frame, which is more than any finger)
			p.try_animate()
			p.taunt()
			for h in hosts:
				h.c_power(key)
				if i % 3 == 0:
					h.c_loadout(p.loadout["angel"], p.loadout["demon"])
			p.test_input = {"dir": Vector2(0, 1) if i % 120 < 20 else (Vector2(0, -1) if i % 120 < 40 else Vector2.ZERO), "jump": i % 200 < 3}
			await _tell()
		p.test_input = {}
		p.animate_pressed.disconnect(on_e)
		p.taunted.disconnect(on_taunt)
		if form != "":
			check(said[0] > 3 and said[1] > 0 and hosts.all(func(h): return int(h.peers[7].get("anim_n", 0)) == p.anim_presses), "%s: %d presses of E, and every line knows of the last (%s)" % [form, said[0], hosts.map(func(h): return h.peers[7].get("anim_n", 0))])
		check(hosts.all(func(h): return h._too_much.is_empty()), "...nothing they send is too much")
		await _clean("%s, E, the tub's button and taunts for 15 s" % (form if form != "" else "a demon"))


# Settings and keys changed while running about; each change may stand their game still for a moment.
func _settings() -> void:
	_map([{"type": "block", "pos": [4, 0.5, 0], "size": [3, 1, 3]}])
	for who: String in ["angel", "demon"]:
		await _round(who)
		_watch(who)
		var p = main.player
		_put(Vector3(0, 0.05, 0))
		var kept := {}
		for id in ["graphics", "render_scale", "ui_scale", "chat_size", "music", "sound", "mouse_speed", "invert_look", "show_fps"]:
			kept[id] = main.setting(id)
		var n := 0
		for e: Array in [["graphics", 0], ["graphics", 3], ["graphics", 1], ["render_scale", 0.5], ["ui_scale", 1.5], ["chat_size", 30], ["music", 0.1], ["sound", 0.2], ["mouse_speed", 2.0], ["invert_look", true], ["show_fps", true], ["graphics", 2]]:
			for i in 50:
				p.test_input = {"dir": Vector2.from_angle(n * 1.1), "run": true, "jump": i % 25 < 3}
				await _tell()
			if n % 4 == 0:
				main.open_settings()
			main.set_setting(e[0], e[1])
			clock += [0.0, 0.3, 0.9, 1.4][n % 4]      # (a standstill, most likely in mid-air)
			if n % 4 == 3:
				main.close_settings()
			n += 1
		main.close_settings()
		for id in kept:
			main.set_setting(id, kept[id])
		p.test_input = {}
		check(main.settings_screen == null, "the Settings screen is shut again")
		await _clean("the settings changed in the middle of a round, %s" % who)
