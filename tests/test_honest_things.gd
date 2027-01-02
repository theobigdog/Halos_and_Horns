# The rest of test_honest_moves.gd (its three hosts and its lines): honest players among the things of Dec 24 and 25. Into, about
# and out of hot tubs of every size, up the umpire's chair and off it, over nets, tables, benches and the edges of courts, stretched
# ones too, through water one wades in and over water one walks on, as an angel, a demon, and things down to an apple and lower still;
# every new prop copied from as far off as the game lets one, over a line that loses the moment itself too, and possessed; E, the
# tub's button and taunts as fast as one can press them; the settings changed in mid-round; and (Dec 26) shoved into things as
# something heavy, themselves and their decoy: what they pass on is all believed. Nothing may be refused, nothing may
# count against anybody, and a demon has to be on every screen what they are on their own.
#   godot --headless --fixed-fps 60 -s res://tests/test_honest_things.gd           (ONLY=tubs,copies: those)
extends "res://tests/test_honest_moves.gd"

const InItsPlace = preload("res://tests/in_its_place.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Tub = preload("res://scripts/hot_tub.gd")
const NC = preload("res://scripts/net_courts.gd")
# (the bat and the racket are lower than anything one can be: harder than it ever gets)
const TINY := ["sport_paddle_pong", "sport_racket_tennis", "sport_ball_can", "apple"]
const COPIES := [["town_grill", {}], ["town_grill", {"scale": 4.0}], ["town_bin", {}], ["beehive_hanging", {}], ["beehive_hanging", {"scale": 3.0}],
		["clock_grandfather", {}], ["clock_grandfather", {"scale": 0.5}], ["clock_coffin", {}], ["clock_school_mounted", {}], ["clock_mantel", {"scale": 2.0}], ["cutlery_fork", {"scale": 0.25}], ["med_tankard", {"scale": 0.3}],   # (Dec 26)
		["wheelie_bin", {"color": "c02020"}], ["wheelie_bin", {"color": "20a040", "scale": 2.0}], ["trash_can", {"state": 1}], ["trash_can", {"state": 2, "color": "4060c0"}]]


var highest := 0.0


func _run() -> void:
	day = Time.get_unix_time_from_system() - clock
	Rides.preview_time = day + clock
	for i in 5:
		await physics_frame
	var parts := {"tubs": _tubs, "placed": _placed, "hatches": _hatches, "two_spots": _two_spots, "courts": _courts, "chair": _chair, "water": _water, "copies": _copies, "as_one": _as_one, "presses": _presses, "settings": _settings, "shoves": _shoves,
			"ladders": _ladders, "portals": _portals, "rides": _rides, "pads": _pads, "slopes": _slopes, "dashes": _dashes, "rules": _rules, "teleports": _teleports, "low": _low}
	var only := _said("ONLY").split(",", false)
	for k: String in parts:
		if k in (_mine() if only.is_empty() else Array(only)):
			await parts[k].call()
	print("%d failed" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


# Which of them are this suite's (all together they take too long for one): the rest are test_honest_hands.gd's, test_honest_ways.gd's
# and test_honest_climbs.gd's. ONLY= takes any of them in any of these.
func _mine() -> Array:
	return ["tubs", "courts", "chair", "water"]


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
	held = _none()
	last = p.global_position
	_moved_by_host(last)


# Off to one goal after the other, with jumps, runs, turns and stops on the way.
func _roam(goals: Array, secs: float, no_run := false) -> void:
	var p = main.player
	var to: Vector3 = goals.pick_random()
	var left := 0
	var run := false
	highest = p.global_position.y
	for i in int(secs * 60.0):
		var way: Vector3 = to - p.global_position
		if left <= 0 or Vector2(way.x, way.z).length() < 0.25:
			to = goals.pick_random()
			left = randi_range(60, 200)
			run = randf() < 0.6 and not no_run
		left -= 1
		way = to - p.global_position
		p.test_input = {"dir": Vector2(way.x, way.z).normalized(), "run": run, "jump": i % 37 < 3 or i % 400 > 340, "fly": "fly" in p.loadout["demon"] and p.role == "demon" and i % 900 > 820 and p.hatred > 30.0,
				"sneak": i % 500 > 460}
		if p.role == "angel" and i % 170 == 169:
			_dash()
		await _tell()
		highest = maxf(highest, p.global_position.y)
	p.test_input = {}


func _clean(what: String) -> void:
	main.player.test_input = {}
	for i in 400:   # (till they stand still, and a good while after)
		await _tell()
	for i in 600:   # (and till no line is quiet just now: what they stand on may go on. Nor a host waiting for the first word from where it put them: net_game.gd MOVED_WAIT)
		if clock > maxf(maxf(float(gap[1]), float(hangs[1])), blocked) + 0.2 and hosts.all(func(h) -> bool: return float(h.peers[7].get("moved_wait", 0.0)) + 0.2 < clock):
			break
		await _tell()
	var bad := []
	var off: float = 0.3 + main.player.velocity.length() * 0.15   # (a crate left on a bouncy pad goes on bouncing: a line may be that late)
	for n in LINES.size():
		var rec: Dictionary = hosts[n].peers[7]
		if float(rec.get("strikes", 0.0)) > 0.0 or rec["form"] != main.player.possessed_type or (rec["pos"] as Vector3).distance_to(main.player.global_position) > off:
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


# Put beside a tub by the host just when a line goes quiet, and off round it or over it at once.
func _placed() -> void:
	for s: Vector3 in [Vector3.ONE, Vector3(2, 1.4, 1.6), Vector3(2, 2.6, 2)]:
		_map([{"type": "building", "kind": "hot_tub", "pos": [0, 0, 0], "size": [s.x, s.y, s.z]}])
		var d := Tub.dims(s)
		var half: Vector2 = d["half"]
		var mid := Vector3(0, 0, d["z"])
		var foot := mid + Vector3(0, 0.05, half.y + 1.0 + float(d["tread"]) * int(d["steps"]))
		var goals := [mid, foot, mid + Vector3(half.x + 1.5, 0, 0), mid - Vector3(half.x + 1.5, 0, 0), mid - Vector3(0, 0, half.y + 1.5)]
		await _round("demon")
		_watch("demon")
		for go in 24:
			_put(foot, (["", "sport_beachball", "sport_court_bench"] + TINY)[go % (3 + TINY.size())])
			var from := clock + randf_range(-0.2, 0.6)
			while clock < from:
				await _tell()
			gap = [clock, clock + randf_range(0.7, 2.5)]
			hangs = [clock, clock + randf_range(0.7, 2.5)]
			await _roam(goals, 3.5)
		await _clean("put beside a hot tub at %s just when a line goes quiet" % s)


# On Halo Works' belts, at the hatches they go through: walking, jumping and carried, everything that fits, and an angel, who
# is held up at the demons'.
func _hatches() -> void:
	main.load_map(MapData.load_file("res://maps/halo_works.json"))
	var y := 0.65
	var places := {
		"the demons' hatch": [Vector3(22.1, y, 8.6), Vector3(22.1, y, 7.4), Vector3(21.7, y, 8.35), Vector3(22.5, y, 8.35), Vector3(21.7, y, 7.65), Vector3(22.5, y, 7.65),
				Vector3(22.1, y, 8.3), Vector3(22.0, y, 9.5), Vector3(22.0, y, 6.6), Vector3(23.4, 0.1, 8.5)],
		"the big hatch": [Vector3(-12.3, y, -0.5), Vector3(-13.7, y, -0.5), Vector3(-12.65, y, -0.1), Vector3(-12.65, y, -0.9), Vector3(-13.35, y, -0.1), Vector3(-13.35, y, -0.9),
				Vector3(-12.7, y, -0.5), Vector3(-11.5, y, -0.5), Vector3(-14.5, y, -0.5), Vector3(-12.3, 0.1, 0.8)]}
	for what: String in places:
		var goals: Array = places[what]
		for form: String in ["", "angel", "apple"] + (["crate", "barrel", "pumpkin"] if what == "the big hatch" else []):
			var role := "angel" if form == "angel" else "demon"
			await _round(role)
			_watch(role)
			for go in 5:
				_put(goals[go % goals.size()], "" if form == "angel" else form)
				await _roam(goals, 6.0, go % 2 == 0)
				main.player.test_input = {}
				for i in 90:   # (and just carried along)
					await _tell()
			_verdict("%s of a belt, %s" % [what, form if form != "" else "a demon"])


# Two hatches on Halo Works, the same words every time: a demon the belt takes in under the low edge, standing up (as a player's own
# game said it), and a crate that turns in the big one (made up). And who is too big stays out.
func _two_spots() -> void:
	var works: Dictionary = MapData.load_file("res://maps/halo_works.json")
	var small := 0
	for piece: Dictionary in works["pieces"]:
		if piece.get("kind", "") == "hw_belt_low" and is_equal_approx(float(piece["pos"][0]), 21.0):
			small += 1
	check(small == 2, "the small hatches are where they were, on both sides of the wall")
	main.load_map(works)
	var under := [Vector3(22.001, 0.618, 8.338), Vector3(22.0, 0.615, 8.318), Vector3(21.999, 0.608, 8.297), Vector3(21.999, 0.602, 8.286), Vector3(21.999, 0.591, 8.229),
			Vector3(21.998, 0.567, 8.124), Vector3(21.998, 0.577, 8.114), Vector3(21.997, 0.575, 8.101), Vector3(21.996, 0.62, 7.57), Vector3(21.997, 0.62, 7.513), Vector3(21.997, 0.62, 7.265)]
	var turns := []
	for i in 12:
		turns.append([Vector3(-12.9 + i * 0.01, 0.621, -0.5), minf(i * 0.1, 0.6)])
	for i in 12:
		turns.append([Vector3(-12.78 + i * 0.03, 0.621, -0.5), maxf(0.6 - i * 0.1, 0.0)])
	var through := range(20).map(func(i: int) -> Vector3: return Vector3(22.0, 0.621, 8.65 - i * 0.07))
	for it: Array in [["a demon under the edge of the small hatch", "demon", "", under, true], ["a crate that turns in the big hatch", "demon", "crate", turns, true],
			["a barrel through the small hatch", "demon", "barrel", through, false], ["an angel through the small hatch", "angel", "", through, false]]:
		await _round(it[1])
		_watch(it[1])
		var h = hosts[0]
		var rec: Dictionary = h.peers[7]
		var words: Array = (it[3] as Array).map(func(w) -> Array: return w if w is Array else [w, 0.0])
		rec["form"] = it[2]
		h._place(rec, words[0][0])
		for i in 150:   # (long there)
			h.clock += 1.0 / 30.0
			h.c_state(words[0][0], words[0][1], it[2], false, false, Transform3D.IDENTITY, -1.0, -1.0)
		var before: int = h.cheat_log.size()
		for w: Array in words:
			h.clock += 1.0 / 30.0
			h.c_state(w[0], w[1], it[2], false, false, Transform3D.IDENTITY, -1.0, -1.0)
		var log: Array = Array(h.cheat_log).slice(before)
		var there: float = (rec["valid_pos"] as Vector3).distance_to(words[-1][0])
		if it[4]:
			check(before == 0 and log.is_empty() and there < 0.05, "%s: the host leaves them be, and they get where they are going (%.2f m off, %s)" % [it[0], there, log])
		else:
			check(before == 0 and there > 1.0, "%s: too big, and stays on this side (%.2f m off, %s)" % [it[0], there, log])
		for other in hosts:
			other._clear_remotes()
			other.free()
		hosts = []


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


# Each of our hosts has a copy of them, which stands where they are: who falls as a ball goes by the ball's own code, and that would land on it as on
# anybody who looks like a prop (look_alikes.gd). In a real match there is nobody there. (Dec 29)
func _out_of_the_way() -> void:
	for h: Node in hosts:
		for g: StringName in [&"snow_walker", &"demon"]:
			h.remotes[h.peers[7]["eid"]].remove_from_group(g)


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
			held = _none()
			clock += 5.0
			p.force_possess(type)
			if p.possessed_type != type:
				refused.append("%s, %s: no room" % [type, how])
			# off at a run, and the bad line says nothing for the first half second
			blocked = clock + 0.5
			for i in 90:
				p.test_input = {"dir": Vector2(0, 1), "run": true}
				await _tell()
				_out_of_the_way()
			p.test_input = {}
			for i in 30:
				await _tell()
				_out_of_the_way()
			for n in LINES.size():
				if hosts[n].peers[7]["form"] != type or not hosts[n].cheat_log.is_empty():
					refused.append("%s, %s, %.1f m off, line %d: a %s there %s" % [type, how, reach, n, hosts[n].peers[7]["form"], hosts[n].cheat_log.slice(0, 2)])
				hosts[n]._clear_remotes()
				hosts[n].free()
			hosts = []
	check(refused.is_empty(), "%d props copied from as far off as one can aim, level, from below and from above (at most %.1f m: %s): all of them believed %s" % [list.size(), furthest[0], furthest[1], refused])
	any_copy = true


# In the place of each of the new props, loose and fixed, and off with it: no host minds anything they do there.
func _as_one() -> void:
	any_copy = false
	var bad := []
	for e: Array in COPIES + [["sport_court_bench", {}], ["sport_ball_machine", {}]]:
		for fixed: bool in [false, true]:
			var piece := {"type": "prop", "prop": e[0], "pos": [0, 0, -6], "fixed": fixed}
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
			InItsPlace.put(main, 0)
			for h in hosts:
				h.peers[7]["form"] = type
				h.peers[7]["form_at"] = h.now()
				h.peers[7]["yaw"] = q.rotation.y
				h._place(h.peers[7], q.global_position)
				h.remotes[h.peers[7]["eid"]].apply_state(q.global_position, q.rotation.y, type, "demon")
			held = _none()
			last = p.global_position
			for i in 60:
				await _tell()
			for i in 300:
				p.test_input = {"dir": Vector2(0, 1).rotated(i * 0.01), "run": i % 200 < 120, "jump": i % 60 < 3}
				await _tell()
			p.test_input = {}
			for i in 40:
				await _tell()
			for n in LINES.size():
				if p.possessed_type != type or hosts[n].peers[7]["form"] != type or not hosts[n].cheat_log.is_empty():
					bad.append("%s, line %d: %s %s" % [type, n, hosts[n].peers[7]["form"], hosts[n].cheat_log.slice(0, 2)])
				hosts[n]._clear_remotes()
				hosts[n].free()
			hosts = []
	check(bad.is_empty(), "as each of the new props, loose and fixed, and run off with: nothing refused %s" % [bad])
	any_copy = true


# ---------------------------------------------------------------- shoved (Dec 26)

const SENDS := [0.02, 0.09, 0.22, 0.05, 0.12]     # s: how long the host's word takes to them, and theirs to the host, over each of the lines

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
				for i in 300:      # (and till each host has heard what they are now: one is only as heavy as it knows)
					if hosts.all(func(h: Node) -> bool: return h.peers[7]["form"] == p.possessed_type):
						break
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
				var told := shoves.map(func(_s: Array) -> Array: return SENDS.map(func(_n: float) -> bool: return false) + [false])
				var heard := SENDS.map(func(_n: float) -> int: return 0)
				var most: float = SENDS.max()
				var asked := {}   # the thing -> when they last shoved it by walking into it
				who._bump_ready.clear()
				while clock < from + 3.4:
					await _tell()
					_by_our_clock(who._bump_ready, things, asked)
					for i in shoves.size():
						for n in SENDS.size() + 1:   # (each host so long before their game hears of it)
							if not told[i][n] and clock >= from + shoves[i][0] + most - (SENDS[n] if n < SENDS.size() else 0.0):
								told[i][n] = true
								if n == SENDS.size():
									who.shove(shoves[i][1])
								elif decoy:
									hosts[n].shove_minion(hosts[n].remotes[recs[n]["eid"]], shoves[i][1])
								else:
									hosts[n].shove_node(hosts[n].remotes[recs[n]["eid"]], shoves[i][1])
					for n in LINES.size():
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
								cut.append("%s, line %d, %.2f s after, says %.1f, gets %.1f (it was asked for %d times)" % [form, n, s[0] - from - (shoves[0][0] + most if not walks else 0.0), claim.length(), got, said.filter(func(o: Array) -> bool: return o[2] == s[2]).size()])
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
			check(given > 8 * LINES.size() and hard > (3 * LINES.size() if knock > 1.0 else -1), "%s: slides into crates %d times, %d of them harder than anybody runs into one (%.1f at most)" % [what, given / LINES.size(), hard / LINES.size(), hardest])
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
				main.menus.open("esc")
				main.open_settings()
			main.set_setting(e[0], e[1])
			clock += [0.0, 0.3, 0.9, 1.4][n % 4]      # (a standstill, most likely in mid-air)
			if n % 4 == 3:
				main.close_settings()
				main.close_pause()
			n += 1
		main.close_settings()
		main.close_pause()
		for id in kept:
			main.set_setting(id, kept[id])
		p.test_input = {}
		check(main.menus.base == "", "Settings and the paused menu are shut again")
		await _clean("the settings changed in the middle of a round, %s" % who)


# ---------------------------------------------------------------- every way there is of getting about (Dec 28)
# (`top`: how high they have to have been, or nothing was tried.)

func _about_there(what: String, goals: Array, start: Vector3, secs: float, ways: Array, top := -INF) -> void:
	for w: Array in ways:      # [who, their skills, as what]
		await _round(w[0])
		_watch(w[0], w[1])
		_put(start, w[2])
		var most := -INF
		if top > -INF:      # (all the way up first: picking at random, they don't always get there)
			await _roam([goals[1]], 6.0)
			most = highest
		for part in 4:
			await _roam(goals, secs * 0.25)
			most = maxf(most, highest)
		if top > -INF:
			check(most >= top, "%s, %s with %s%s: up to %.1f m" % [what, w[0], w[1][1], "" if w[2] == "" else " as a " + w[2], most])
		await _clean("%s, %s with %s%s" % [what, w[0], w[1][1], "" if w[2] == "" else " as a " + w[2]])


const LEAPER := ["angel", ["dash", "leap"], ""]
const JUMPER := ["angel", ["dash", "cherub"], ""]
const FLYER := ["demon", ["guise", "fly"], ""]
const WALKER := ["demon", ["guise", "teleport"], ""]


func _ladders() -> void:
	for kind: String in ["medieval/ladder_wall", "dungeon/ladder_iron", "medieval/ladder_lean", "medieval/ladder_step", "medieval/ladder"]:
		var high: float = 6.0 if kind.ends_with("_wall") or kind.ends_with("_iron") or kind.ends_with("_lean") else 2.0
		var back := 1.9 if kind.ends_with("_lean") else 0.25
		var pieces := [{"type": "model", "model": kind, "pos": [0, 0, 0], "size": [1, 2 if high > 3.0 else 1, 1]}]
		if high > 3.0:
			pieces.append({"type": "block", "pos": [0, high * 0.5, -back - 2.0], "size": [5, high, 4]})
		_map(pieces)
		var foot := Vector3(0, 0.05, 2.0)
		await _about_there(kind, [foot, Vector3(0, 0, -back - 2.0), Vector3(0, 0, -back - 2.0), Vector3(3.5, 0, 1.0)], foot, 24.0, [LEAPER, JUMPER, WALKER], high * 0.6 if high > 3.0 else -INF)


func _gate(pos: Array, rot: Array, channel: int, radius := 1.2) -> Dictionary:
	return {"type": "portal", "pos": pos, "rot": rot, "channel": channel, "way": 0, "radius": radius}


func _portals() -> void:
	# (wall to wall; the floor below a high ledge to a wall, and to the floor somewhere else: what they fell comes out sideways, or up)
	_map([_gate([0, 1.3, -6], [0, 0, 0], 1), _gate([14, 1.3, 0], [0, -90, 0], 1), _gate([-8, 0.06, 0], [-90, 0, 0], 2, 1.6), _gate([0, 1.3, 14], [0, 180, 0], 2), _gate([-8, 0.06, 8], [-90, 0, 0], 3, 1.6),
			_gate([10, 0.06, 12], [-90, 0, 0], 3, 1.6), {"type": "bouncy", "pos": [-13, 0.05, 4]}, {"type": "block", "pos": [-13, 4, 0], "size": [4, 8, 4]}])
	var goals := [Vector3(0, 0, -7.5), Vector3(15.5, 0, 0), Vector3(-8, 0, 0), Vector3(0, 0, 15.5), Vector3(-8, 0, 8), Vector3(10, 0, 12), Vector3(0, 0, 0), Vector3(-13, 0, 4), Vector3(-13, 0, 0)]
	await _about_there("through portals", goals, Vector3(0, 0.05, 0), 40.0, [LEAPER, JUMPER, FLYER, WALKER, ["demon", ["guise", "teleport"], "barrel"]])


func _rides() -> void:
	for e: Array in [["carousel", [Vector3.ZERO, Vector3(3, 0, 0), Vector3(-3, 0, 1), Vector3(0, 0, 8), Vector3(8, 0, 0)]], ["merry_go_round", [Vector3.ZERO, Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0.5), Vector3(0, 0, 5), Vector3(5, 0, 0)]],
			["conveyor_belt", [Vector3.ZERO, Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(3, 0, 3), Vector3(-3, 0, -3), Vector3(0, 0, 1)]], ["big_wheel", [Vector3(0, 0, 0.5), Vector3(2, 0, 1), Vector3(-2, 0, 1), Vector3(0, 0, 6), Vector3(5, 0, 3)]]]:
		_map([{"type": "building", "kind": e[0], "pos": [0, 0, 0]}])
		await _about_there("a " + e[0], e[1], Vector3(0.5, 0.05, 7), 30.0, [LEAPER, JUMPER, WALKER, ["demon", ["guise", "fly"], "crate"], ["demon", ["guise", "teleport"], "apple"]])
	# (last, on the big wheel's hand rail, their middle beside it: all that holds them up is a bar thinner than they are)
	for z: float in [3.41, 3.19]:
		await _round("angel")
		_watch("angel", LEAPER[1])
		_put(Vector3(-0.99, 3.65, z))
		for i in 240:
			await _tell()
		check(main.player.is_on_floor() and main.player.global_position.y > 3.4, "they stand on the hand rail at %s" % main.player.global_position)
		await _clean("still, on the big wheel's hand rail")


func _pads() -> void:
	_map([{"type": "bouncy", "pos": [0, 0.05, 0]}, {"type": "bouncy_super", "pos": [8, 0.05, 0]}, {"type": "bouncy_once", "pos": [-8, 0.05, 0]}, {"type": "bouncy_once", "pos": [-8, 0.05, 5]}, {"type": "bouncy", "pos": [0, 8.05, -6]},
			{"type": "block", "pos": [0, 4, -7], "size": [10, 8, 6]}])
	var goals := [Vector3(0, 0, 0), Vector3(8, 0, 0), Vector3(-8, 0, 0), Vector3(-8, 0, 5), Vector3(0, 0, -6), Vector3(4, 0, -7), Vector3(0, 0, 9), Vector3(14, 0, 6)]
	await _about_there("bouncy pads", goals, Vector3(0, 0.05, 6), 40.0, [LEAPER, JUMPER, FLYER, WALKER, ["demon", ["guise", "teleport"], "crate"]], 12.0)


func _slopes() -> void:
	var pieces := []
	for i in 3:      # (ramps of 20, 32 and 44 degrees, up onto a block and off its far side)
		var turn := deg_to_rad([20.0, 32.0, 44.0][i])
		var long := 6.0 / sin(turn)
		pieces += [{"type": "block", "pos": [i * 9 - 9, 3.0 - 0.15 * cos(turn), 0], "rot": [rad_to_deg(turn), 0, 0], "size": [4, 0.3, long]}, {"type": "block", "pos": [i * 9 - 9, 3.0, -3.0 * cos(turn) / sin(turn) - 2.0], "size": [4, 6, 4]}]
	pieces += [{"type": "model", "model": "dungeon/stairs", "pos": [16, 0, 8], "size": [1, 1, 1]}, {"type": "model", "model": "dungeon/stairs_narrow", "pos": [-18, 0, 8], "size": [1, 1, 1]}]
	_map(pieces)
	for i in 3:
		var turn := deg_to_rad([20.0, 32.0, 44.0][i])
		var far_end := 3.0 * cos(turn) / sin(turn)
		await _about_there("a slope of %d degrees" % [20, 32, 44][i], [Vector3(i * 9 - 9, 0, far_end + 2.0), Vector3(i * 9 - 9, 0, -far_end - 2.0), Vector3(i * 9 - 5.5, 0, -far_end - 2.0)], Vector3(i * 9 - 9, 0.05, far_end + 1.5), 24.0,
				[LEAPER, JUMPER, WALKER, ["demon", ["guise", "teleport"], "crate"], ["demon", ["guise", "teleport"], "apple"]], 5.0 if i < 2 else -INF)
	await _about_there("stairs", [Vector3(16, 0, 5), Vector3(16, 0, 11), Vector3(16, 0, 8), Vector3(18, 0, 8)], Vector3(16, 0.05, 13), 24.0, [LEAPER, WALKER, ["demon", ["guise", "teleport"], "crate"]])


# Dashes off a roof, straight up, over walls, one after the other as fast as they come (and three times as fast as that), and a leap
# or a stomp at the end of one.
func _dashes() -> void:
	_map([{"type": "block", "pos": [0, 6, 0], "size": [8, 12, 8]}, {"type": "block", "pos": [0, 2, 14], "size": [16, 4, 1]}, {"type": "block", "pos": [14, 3, 0], "size": [6, 6, 6]}, {"type": "block", "pos": [-16, 1, -6], "size": [4, 2, 4]}])
	for skills: Array in [["dash", "leap"], ["dash", "cherub"]]:
		for quick: bool in [false, true]:
			await _round("angel")
			_watch("angel", skills)
			var p = main.player
			var dashes := 0
			var most := 0.0
			for go in 9:
				_put([Vector3(0, 12.05, 3), Vector3(0, 0.05, 8), Vector3(14, 6.05, 0)][go % 3])
				if quick:
					p.apply_powerup("quick_skills")
					for h in hosts:
						h.peers[7]["quick_skills_until"] = clock + 15.0
						h.peers[7]["skill_ready"] = {}
				for i in 540:
					if i % 30 == 0:
						p.pivot.rotation = Vector3([0.0, 1.3, 0.6, -0.5][randi() % 4], randf() * TAU, 0)
						p.test_input = {"dir": Vector2(0, -1) if randf() < 0.7 else Vector2.ZERO, "run": randf() < 0.7}
					p.test_input["jump"] = i % 50 < 3
					if _dash():
						dashes += 1
					elif skills[1] == "leap" and not p.is_on_floor() and randf() < 0.01:
						p.use_skill(1)
					await _tell()
					most = maxf(most, p.global_position.y)
			check(dashes > (30 if quick else 14) and most > 18.0, "%d dashes, up to %.1f m" % [dashes, most])
			await _clean("dash after dash with %s%s" % [skills[1], ", three times as fast" if quick else ""])


# The Custom rules that change how fast, how high and how hard everybody falls.
func _rules() -> void:
	for e: Array in [["low gravity, everything high and fast", {"gravity": 0.4, "angel_jump": 2.0, "demon_jump": 2.0, "leap_jump": 1.6, "angel_speed": 1.8, "demon_speed": 1.8, "dash_speed": 2.0, "fly_rise": 2.0, "fly_drain": 0.25}],
			["low gravity alone", {"gravity": 0.4}], ["heavy and slow", {"gravity": 2.0, "angel_jump": 0.5, "demon_jump": 0.5, "angel_speed": 0.5, "demon_speed": 0.5, "dash_speed": 0.5}]]:
		_map([{"type": "block", "pos": [0, 2, 0], "size": [6, 4, 6]}, {"type": "block", "pos": [9, 1, 0], "size": [6, 2, 6]}, {"type": "bouncy", "pos": [-9, 0.05, 0]}])
		main.GameRules.current = main.GameRules.clean(e[1])
		var goals := [Vector3(0, 0, 0), Vector3(9, 0, 0), Vector3(-9, 0, 0), Vector3(-9, 0, 9), Vector3(9, 0, 9), Vector3(16, 0, -16), Vector3(-16, 0, -16)]
		for w: Array in [LEAPER, JUMPER, FLYER, WALKER]:
			await _round(w[0])
			main.GameRules.current = main.GameRules.clean(e[1])
			_watch(w[0], w[1])
			_put(Vector3(0, 0.05, 6))
			await _roam(goals, 30.0)
			await _clean("%s, %s with %s" % [e[0], w[0], w[1][1]])
	main.GameRules.current = main.GameRules.clean({})


# The host puts them somewhere (a Teleport): it knows of it first, words from the old place are still on their way, and they run on at once.
func _teleports() -> void:
	_map([{"type": "block", "pos": [0, 2, 0], "size": [10, 4, 0.4]}, {"type": "block", "pos": [8, 1.5, 6], "size": [0.4, 3, 8]}])
	for near: bool in [true, false]:      # (just over the wall, or far off)
		await _round("demon")
		_watch("demon", ["guise", "teleport"])
		var p = main.player
		_put(Vector3(0, 0.05, 3))
		for go in 24:
			var side := 1.0 if go % 2 == 1 else -1.0
			var dest := Vector3(randf_range(-3, 3), 0.05, side * (1.2 if near else 12.0))
			gap = [0.0, clock]      # (no hole just now: what the host says comes through)
			hangs = [0.0, clock]
			for i in 6:
				p.test_input = {"dir": Vector2(0, side), "run": true}      # (on at the wall all the while)
				await _tell()
			for h in hosts:
				h._place(h.peers[7], dest)
				h._landed(h.peers[7])
			for i in 9:
				await _tell()
			p.teleport_to(dest)
			last = dest
			var way := Vector2.from_angle(randf() * TAU)
			for i in 100:
				p.test_input = {"dir": way if i % 50 < 40 else -way, "run": true, "jump": i % 45 < 3}
				await _tell()
		await _clean("put %s by the host" % ("just across a wall" if near else "far off"))


# Wherever on the maps one can stand lower than the land about it (graves, ditches, basins).
func _low() -> void:
	for m: String in Array(DirAccess.get_files_at("res://maps")).filter(func(f): return f.ends_with(".json")).map(func(f): return f.get_basename()):
		main.load_map(MapData.load_file("res://maps/%s.json" % m))
		await _round("demon")
		_watch("demon", ["guise", "teleport"])
		var spots := low_spots(0.3)
		var least := 0.0
		for q: Vector3 in spots:
			least = minf(least, q.y - main.terrain_height(Vector2(q.x, q.z)))
		spots.shuffle()
		for q: Vector3 in spots.slice(0, 12):
			_put(q + Vector3.UP * 0.02, "" if randf() < 0.4 else ["crate", "apple", "barrel"].pick_random())
			for i in 150:
				main.player.test_input = {"dir": Vector2.from_angle(int(i / 40) * 1.7), "run": i % 80 > 40, "jump": i % 45 < 3}
				await _tell()
		await _clean("%s: %d low spots, the lowest %.2f m under the land" % [m, spots.size(), least])
