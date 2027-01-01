# What is heard and seen as something loose lands, runs into a wall or goes over (Dec 26: it is heard from where it is, whoever it is, on every
# screen). Listened to, side by side and knocked alike: a real prop, a practice bot, a disguised player on their own screen, on the host's, and on
# two more, one on a good line and one on a bad one; and the minion they sent out, on all of those (sent_out). Which sound, how loud, where it comes from (all the while), when, and the dust.
#   godot --headless -s res://tests/test_thuds.gd        (NOT with --fixed-fps: sounds and other players go by the real clock. -- --only=lamp,blast)
extends "res://tests/test_shoves.gd"

const NetGame = preload("res://scripts/net_game.gd")
const Knock = preload("res://scripts/knock.gd")
const Effects = preload("res://scripts/effects.gd")
const PLAYER := 3
const LANES := {"a real prop": -15.0, "a practice bot": -9.0, "their own screen": -3.0, "the host's screen": 3.0, "another screen": 9.0, "another on a bad line": 15.0}   # m along z: one place each, all alike
const MINE := -3.0
const HOSTS := 3.0
const WALL := 2.8       # m along x: its face
const LEDGE := -10.0    # m along x: its edge, 1 m up
const BANK := 23.0      # m along x: the top edge of a bank, 1.5 m up and too steep to stand on (54 degrees), past the belts
const GATE := -20.0     # m along x: a gate that swings, right behind whatever stands there

var host: Node
var wire: Wire
var games := []         # [[a guest's game, whose lane is its, how long word takes, up to so much more, how much of it is lost, [[when, what, args], ...]], ...]
var to_player := []     # [[at which step, a shove], ...]
var line := 3           # steps a word of the host takes to the player
var told := []          # everything the host sent the guests that isn't where everybody is: [kind, args]
var things := {}        # name -> node
var voices := []
var dusty := []
var ears: Ears
var heard := {}         # name -> [[when, how loud, where, how far off its middle at most, the voice], ...]
var ways := {}          # name -> [[when, its middle], ...]
var dusts := {}         # name -> [[when, where, how big], ...]
var tick := 0
var sent_out := false   # it isn't the player this time but their minion (Dec 27: decoys go with a shove too)
var me: Node3D          # ...whichever it is, on their own screen


class Wire extends MultiplayerAPIExtension:
	var sender := 0
	var sent := []
	func _rpc(peer: int, _object: Object, method: StringName, args: Array) -> Error:
		sent.append([peer, str(method), args])
		return OK
	func _get_remote_sender_id() -> int:
		return sender
	func _get_unique_id() -> int:
		return 1


class Ears extends Node:   # (after everything else in a picture)
	var what := Callable()
	func _init() -> void:
		process_priority = 1000
	func _process(_d: float) -> void:
		what.call()


func here() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _run() -> void:
	node_added.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			voices.append(n)
		elif n is MeshInstance3D and n.material_override != null and n.material_override == Effects._mat("billow"):
			dusty.append(n))
	ears = Ears.new()
	ears.what = _listen
	root.add_child(ears)
	await frames(5)
	var pieces := []
	for z: float in LANES.values():
		pieces.append(block(Vector3(WALL + 0.2, 1.0, z), Vector3(0.4, 2.0, 4.0)))
		pieces.append(block(Vector3(LEDGE - 2.0, 0.5, z), Vector3(4.0, 1.0, 4.0)))
		pieces.append(block(Vector3(BANK - 1.5, 0.75, z), Vector3(3.0, 1.5, 4.0)))
		pieces.append({"type": "block", "pos": [BANK + 1.0 * cos(deg_to_rad(54.0)) - 0.5 * sin(deg_to_rad(54.0)), 1.5 - 1.0 * sin(deg_to_rad(54.0)) - 0.5 * cos(deg_to_rad(54.0)), z], "size": [2.0, 1.0, 4.0], "rot": [0, 0, -54.0]})
		pieces.append({"type": "model", "model": "yard/privacy_gate_push", "pos": [GATE, 0, z + PropLib.dims("crate").z * 0.5 + 0.15]})
	await start({"size": 60, "random_props": 0, "pieces": pieces})
	main.time_left = -1.0
	_net()
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--only="))
	for c: Array in [
			["lamp", "a lamp knocked over", "lamp", Vector3(-4, 0, 0), 5.2, 2.0, 1],
			["wall", "a stack of books shoved into a wall", "books", Vector3(2.0, 0, 0), 2.4, 1.5, 1],
			["against", "a crate shoved into the wall it stands against", "crate", Vector3(WALL - PropLib.dims("crate").x * 0.5 - 0.02, 0, 0), 8.3, 1.5, 1],
			["ledge", "a crate pushed off a ledge", "crate", Vector3(LEDGE - 0.6, 1, 0), 8.3, 2.0, 1],
			["barrel", "a barrel knocked over", "barrel", Vector3(-2, 0, 0), 8.3, 2.5, 1],
			["pumpkin", "a pumpkin rolled into a wall", "pumpkin", Vector3(0.5, 0, 0), 5.2, 1.5, 1],
			["again", "a crate run into three times", "crate", Vector3(1.36, 0, 0), 5.2, 2.2, 3],
			["bank", "a crate shoved onto a bank", "crate", Vector3(BANK - 0.7, 1.5, 0), 8.3, 3.2, 1],
			["bank", "a pumpkin shoved onto a bank", "pumpkin", Vector3(BANK - 0.7, 1.5, 0), 3.4, 4.5, 1],
			["blast", "a crate blown up into the air", "crate", Vector3(-4, 0, 0), 0.0, 2.2, 1]]:
		if only.is_empty() or c[0] in only[0].trim_prefix("--only=").split(","):
			await _alike(c[1], c[2], c[3], c[4], c[5], c[6])
	sent_out = true
	for c: Array in [
			["lamp", "a decoy: a lamp knocked over", "lamp", Vector3(-4, 0, 0), 5.2, 2.0, 1],
			["wall", "a decoy: a stack of books shoved into a wall", "books", Vector3(2.0, 0, 0), 2.4, 1.5, 1],
			["ledge", "a decoy: a crate pushed off a ledge", "crate", Vector3(LEDGE - 0.6, 1, 0), 8.3, 2.0, 1],
			["bank", "a decoy: a barrel shoved onto a bank", "barrel", Vector3(BANK - 0.7, 1.5, 0), 8.3, 3.2, 1],
			["blast", "a decoy: a crate blown up into the air", "crate", Vector3(-4, 0, 0), 0.0, 2.2, 1]]:
		if only.is_empty() or "decoys" in only[0].trim_prefix("--only=").split(","):
			await _alike(c[1], c[2], c[3], c[4], c[5], c[6])
	sent_out = false
	for part: Array in [["balls", _balls], ["ballsoff", _balls_off_things], ["ballsrun", _balls_on_the_run], ["under", _from_under], ["others", _others_in_the_way], ["on", _goes_on_himself], ["belt", _on_a_belt], ["gate", _at_a_gate], ["himself", _by_themselves], ["unseen", _unseen], ["words", _words]]:
		if only.is_empty() or part[0] in only[0].trim_prefix("--only=").split(","):
			await (part[1] as Callable).call()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# A host who hears from the player, and two games that hear from it.
func _net() -> void:
	host = _new_game()
	host.main = main
	host.is_host = true
	host.phase = "hunting"
	host.any_copy = true
	host.auto_kick = false
	host.name = "Host"
	root.add_child(host)
	host.set_process(false)
	host.set_physics_process(false)
	wire = Wire.new()
	set_multiplayer(wire, host.get_path())
	host.peers = {1: host._new_record("Host"), 2: host._new_record("Watcher"), PLAYER: host._new_record("Hider")}
	for id in host.peers:
		var rec: Dictionary = host.peers[id]
		rec["role"] = "demon" if id == PLAYER else "angel"
		host._new_body(rec)
		rec["in_round"] = true
		host._reset_round_mirrors(rec)
		host._place(rec, player.global_position + Vector3(0, 0, HOSTS - MINE) if id == PLAYER else Vector3(id * 2.0, 0, 25))
		rec["grace_until"] = 0.0
		rec["moved_until"] = 0.0
	var body: Node3D = host._get_or_make_remote(host.peers[PLAYER]["eid"])
	body.snap = true
	body.collision_layer = 0
	body.add_collision_exception_with(player)   # (one and the same, twice in one world)
	seed(20261226)
	for q: Array in [["another screen", 0.06, 0.0, 0.0], ["another on a bad line", 0.1, 0.06, 0.1]]:
		var g: Node = _new_game()
		g.main = main
		g.my_eid = host.peers[2]["eid"]
		games.append([g] + q + [[]])
	physics_frame.connect(_mail)


func _new_game() -> Node:
	return NetGame.new()


# (whatever else the host says, in the lane of that game: tests/test_jingle_seen.gd)
func _told_too(_g: Array, _what: String, _args: Array, _off: Vector3) -> void:
	pass


func copy_of(g: Node) -> Node3D:
	return g.remotes.get(host.minions[PLAYER]["eid"] if sent_out else host.peers[PLAYER]["eid"])


# Out goes their minion, there, and they stand far off in their own body. (The host's word for it, as net_game.gd minion_spawned has it.)
func _send_out(type: String, at: Vector3) -> Node3D:
	player.unpossess()
	player.test_input = {}
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(20, 0.02, -20)
	await frames(2)   # (till their body is gone from there: they may have been left right where it comes)
	main._spawn_my_minion(at + Vector3.UP * 0.05, PropLib.type_names().find(type))
	var m: Node3D = player.minion
	m.rotation.y = 0.0
	m._fidget_timer = INF
	m.life = 1000.0
	var rec := {"pos": m.global_position + Vector3(0, 0, HOSTS - MINE), "yaw": 0.0, "form": type, "role": "demon", "ride_at": -1.0, "hp": 100.0, "until": host.now() + 1000.0,
			"last_time": host.now(), "pushed": 0.0, "pushed_until": 0.0}
	host._new_body(rec)
	host.minions[PLAYER] = rec
	var body: Node3D = host._get_or_make_remote(rec["eid"])
	body.net = host
	body.snap = true
	body.collision_layer = 0
	body.add_collision_exception_with(m)
	body.apply_state(rec["pos"], 0.0, type, "demon")
	await frames(12)
	return m


# The player's word 30 times a second, the host's 20 times. (Everybody sees them in a lane of their own.)
func _mail() -> void:
	tick += 1
	var t := here()
	if tick % 2 == 0:
		wire.sender = PLAYER
		host.c_state(player.global_position + Vector3(0, 0, HOSTS - MINE), player.shown_yaw(), player.possessed_type, player.flying, player.sneaking, player.prop_pose(), NetGame.tick_time(), player.ride_at)
		if sent_out and is_instance_valid(player.minion) and host.minions.has(PLAYER):
			var m: Node3D = player.minion
			host.c_minion_state(m.global_position + Vector3(0, 0, HOSTS - MINE), m.rotation.y, NetGame.tick_time(), m.ride_at, m.prop_pose())
	if tick % 3 == 0:
		host._relay_states()
	for m: Array in wire.sent:
		if m[0] == PLAYER and m[1] == "s_shoved":
			to_player.append([tick + line, m[2][0], false])
		elif m[0] == PLAYER and m[1] == "s_minion_shoved":
			to_player.append([tick + line, m[2][0], true])
		elif m[0] == 2 and m[1] == "s_fx":
			told.append(m[2])
			for g: Array in games:
				g[5].append([t + g[2], "fx", m[2]])
		elif m[0] == 2 and m[1] == "s_states":
			for g: Array in games:
				if randf() >= g[4]:
					g[5].append([t + g[2] + randf() * g[3], "rows", m[2][0]])
	wire.sent.clear()
	while not to_player.is_empty() and to_player[0][0] <= tick:
		var word: Array = to_player.pop_front()
		if not word[2]:
			main.online_shoved(word[1])
		elif is_instance_valid(player.minion):
			player.minion.shove(word[1].limit_length(30.0))   # (net_game.gd s_minion_shoved)
	for g: Array in games:
		var off := Vector3(0, 0, LANES[g[1]] - HOSTS)
		var due: Array = g[5].filter(func(m: Array) -> bool: return m[0] <= t)
		g[5] = g[5].filter(func(m: Array) -> bool: return m[0] > t)
		for m: Array in due:
			if m[1] == "rows":
				g[0].s_states(m[2].map(func(row: Array) -> Array:
					var r := row.duplicate()
					r[1] += off
					return r))
			elif m[2][0] == "shoved":
				g[0].shoved_there(m[2][1][0] + off, m[2][1][1])
			else:
				_told_too(g, m[2][0], m[2][1], off)
		for b: Node3D in g[0].remotes.values():
			b.collision_layer = 0
	for b: Node3D in host.remotes.values():
		b.collision_layer = 0


# How it is drawn: its middle.
func middle(n: Node3D) -> Vector3:
	var decoy: bool = n.has_method("walk_to")
	if n.get("eid") == null and not decoy:
		return drawn(n).origin
	var look: Node3D = n._look if decoy else n._visual
	return look.global_position + look.global_basis.orthonormalized() * Vector3(0.0, PropLib.height(n.form) * 0.5, 0.0) if look != null and n.form != "" else Vector3(0, -90, 0)


func whose(n: Node) -> String:
	for name: String in things:
		if is_instance_valid(things[name]) and things[name].is_ancestor_of(n):
			return name
	return ""


var patient := 0.0      # s more that a thud may be early or late
var under := []         # what they stand on
var riding := false     # ...and that takes them along...
var begun := {}         # ...from [when, where] each got its shove
var _plays := {}
var _looked := 0.0
var longest := 0.0      # s from one picture to the next at most (a busy PC: nobody can say better than that when it was)

func _listen() -> void:
	var t := here()
	if _looked > 0.0:
		longest = maxf(longest, t - _looked)
	_looked = t
	var mids := {}
	for name: String in things:
		if is_instance_valid(things[name]) and (things[name] != player or player.possessed_type != ""):
			mids[name] = middle(things[name])
			ways[name].append([t, mids[name]])
	voices = voices.filter(func(v) -> bool: return is_instance_valid(v))
	for v: AudioStreamPlayer3D in voices:
		var on: bool = v.playing and Knock._thud != null and v.stream == Knock._thud and v.is_inside_tree()
		var id := v.get_instance_id()
		var name := whose(v) if on else ""
		if on and mids.has(name):
			if not _plays.has(id) or _plays[id][5] != v.pitch_scale:   # (another one while the last still sounds: each has a pitch of its own)
				heard[name].append([t, v.volume_db, v.global_position, 0.0, v, v.pitch_scale])
				_plays[id] = heard[name][-1]
			_plays[id][3] = maxf(_plays[id][3], v.global_position.distance_to(mids[name]))
		elif not on:
			_plays.erase(id)
	for d in dusty:
		if is_instance_valid(d) and d.is_inside_tree():
			for name: String in things:
				if absf(d.global_position.z - LANES[name]) < 3.0 and mids.has(name) and d.global_position.distance_to(mids[name]) < 1.3 \
						and not under.any(func(u: Node3D) -> bool: return d.global_position.distance_to(middle(u)) < d.global_position.distance_to(mids[name])):   # (that is what they stood on: it raises its own)
					dusts[name].append([t, d.global_position, d.scale])
	dusty.clear()


func ready_up(type: String, at: Vector3) -> void:
	things = {}
	for name: String in LANES:
		heard[name] = []
		ways[name] = []
		dusts[name] = []
	things["a real prop"] = real(type, at + Vector3(0, 0, LANES["a real prop"]))
	things["a practice bot"] = bot(type, at + Vector3(0, 0, LANES["a practice bot"]))
	player.pivot.rotation.y = 0.0   # (a belt round a bend turns them)
	if sent_out:
		me = await _send_out(type, at + Vector3(0, 0, MINE))
	else:
		await hide_as(type, at + Vector3(0, 0, MINE))
		me = player
	var rec: Dictionary = host.peers[PLAYER]   # (put there, however far that is: the host takes it for where they are)
	host._place(rec, player.global_position + Vector3(0, 0, HOSTS - MINE))
	rec["grace_until"] = 0.0
	rec["moved_until"] = 0.0
	for i in 600:   # (till everybody sees them there, lying still)
		await physics_frame
		if copy_of(games[1][0]) != null and copy_of(games[1][0]).form == type and middle(copy_of(games[1][0])).distance_to(middle(me) + Vector3(0, 0, LANES[games[1][1]] - MINE)) < 0.01 \
				and [host, games[0][0], games[1][0]].all(func(g: Node) -> bool: return _in_step(copy_of(g))):
			break
	things["their own screen"] = me
	things["the host's screen"] = copy_of(host)
	things["another screen"] = copy_of(games[0][0])
	things["another on a bad line"] = copy_of(games[1][0])
	await frames(30)
	quiet()


func quiet() -> void:
	_plays.clear()
	longest = 0.0
	for name: String in things:
		heard[name] = []
		ways[name] = [[here(), middle(things[name])]]   # (from here on: a busy PC may have it on its way by the next picture)
		dusts[name] = []


func put_away() -> void:
	var them: Array = [things["a real prop"], things["a practice bot"], me]
	things = {}
	if sent_out:
		var eid: int = host.minions[PLAYER]["eid"]
		host.minions.erase(PLAYER)
		for g: Node in [host, games[0][0], games[1][0]]:
			g._remove_remote(eid)
		for g: Array in games:   # (word of it still on its way would have it back)
			g[5].clear()
	for n in them:
		if n == player:
			player.unpossess()
		else:
			n.queue_free()
	await frames(20)


# Host: the real prop, the bot and the player get the same.
func shove(push: Vector3) -> void:
	main.net = host
	main.bump(things["a real prop"], push, null)
	main.bump(things["the host's screen"], push, null)
	main.net = null
	main.bump(things["a practice bot"], push, null)


func blast(at: Vector3) -> void:
	for z: float in [LANES["a real prop"], LANES["a practice bot"]]:
		main._blast_props(at + Vector3(0, 0, z), 2.8, 11.2)
	for g: Array in [[host, "the host's screen"], games[0], games[1]]:   # (every screen by itself)
		main.net = g[0]
		main.mode = "online"
		main._blast_props(at + Vector3(0, 0, LANES[g[1]]), 2.8, 11.2)
		main.mode = "practice"
	main.net = null


# When it first stirred.
func stirred(name: String) -> float:
	if riding:
		return begun[name][0]
	for w: Array in ways[name]:
		if (w[1] as Vector3).distance_to(ways[name][0][1]) > 0.004:
			return w[0]
	return -1.0


func went(name: String, t: float) -> Vector3:
	var at: Vector3 = ways[name][0][1]
	for w: Array in ways[name]:
		if w[0] <= t:
			at = w[1]
	return at - start_of(name)


func start_of(name: String) -> Vector3:
	return begun[name][1] if riding else ways[name][0][1]


# How far from there was that one at most `by` s before or after `t`?
func beside(there: Vector3, name: String, t: float, by: float) -> float:
	var off := there.distance_to(went(name, t))
	for w: Array in ways[name]:
		if absf(w[0] - t) <= by:
			off = minf(off, there.distance_to(w[1] - start_of(name)))
	return off


func _alike(what: String, type: String, at: Vector3, speed: float, secs: float, times: int) -> void:
	for go in GOES:
		await ready_up(type, at)
		if speed == 0.0:
			blast(at - Vector3(1.2, 0, 0))
		for i in times:
			if speed > 0.0:
				shove(Vector3(speed, 0, 0))
			if times > 1:
				await frames(20)
		await create_timer(secs).timeout
		var done := _compare(what, go)
		if done and at.x > BANK - 1.0 and at.y > 1.0:
			var ends := things.keys().map(func(n: String) -> Vector3: return went(n, INF))
			var apart: float = ends.map(func(e: Vector3) -> float: return e.distance_to(ends[0])).max()
			check(ends[0].y < -1.3 and apart < 0.05, "...and on every screen it ends at its foot, at the same place as the real one (%.2f m on, %.2f m down; %.0f mm apart at most)" % [ends[0].x, -ends[0].y, apart * 1000.0])
		await put_away()
		if done:
			return


# The screens go by the clock and the props by the engine's steps, and on a busy PC the engine leaves steps out: then nobody can say what
# should have been heard when. So it is done over again, a few times at most.
const GOES := 10
const BUSY := 0.1       # s a picture took: that was one

func _in_step(c: Node3D) -> bool:
	return not c._snaps.is_empty() and here() - c._off_shown - c.INTERP_DELAY < float(c._snaps[-1][0])


# s: the others are told where somebody is 20 times a second, and see them go from one place to the next (so it is hard to say when they set off).
func slack(name: String) -> float:
	return {"another screen": 0.1, "another on a bad line": 0.15}.get(name, 0.05) + (0.2 if riding else 0.0) + patient   # (on the way already as the shove comes, which the others see the later)


func _compare(what: String, go: int) -> bool:
	if longest > BUSY and go < GOES - 1:
		print("\n%s: once more (longest picture %.0f ms)" % [what, longest * 1000.0])
		return false
	var r := "a real prop"
	print("\n%s (longest picture %.0f ms)" % [what, longest * 1000.0])
	for name: String in things:
		var from := stirred(name)
		print("  %-22s went %s: %s%s" % [name, went(name, INF).snapped(Vector3.ONE * 0.01), ", ".join(heard[name].map(func(h: Array) -> String: return "%.2f s %.1f dB %.2f m off" % [h[0] - from, h[1], h[3]])),
				" | dust %s" % ", ".join(dusts[name].map(func(d: Array) -> String: return "%.2f s %s" % [d[0] - from, (d[1] - Vector3(0, 0, LANES[name])).snapped(Vector3.ONE * 0.01)])) if not dusts[name].is_empty() else ""])
	check(not heard[r].is_empty() and heard[r].all(func(h: Array) -> bool: return h[3] < 0.2), "%s: a real one is heard, and from where it is (%d thuds, %.2f m off at most)" % [what, heard[r].size(), heard[r].reduce(func(m: float, h: Array) -> float: return maxf(m, h[3]), 0.0)])
	for name: String in things:
		if name == r:
			continue
		var why := []
		if heard[name].size() != heard[r].size():
			why.append("%d thuds, a real one %d" % [heard[name].size(), heard[r].size()])
		for i in mini(heard[name].size(), heard[r].size()):
			var a: Array = heard[r][i]
			var b: Array = heard[name][i]
			var late: float = (b[0] - stirred(name)) - (a[0] - stirred(r))
			if absf(late) > slack(name) + longest:
				why.append("the %d. %.2f s late" % [i + 1, late])
			if absf(a[1] - b[1]) > 1.0:
				why.append("the %d. %.1f dB louder" % [i + 1, b[1] - a[1]])
			if b[3] > 0.2:
				why.append("the %d. from %.2f m off" % [i + 1, b[3]])
			var off := beside(went(name, b[0]), r, a[0], longest + maxf(slack(name), 0.3 if riding else 0.0))   # (so much sooner or later, so much further along)
			if off > (0.45 if riding else 0.3):   # (on a belt every screen has them somewhere else as the shove comes)
				why.append("the %d. %.2f m from where the real one was" % [i + 1, off])
			var v: AudioStreamPlayer3D = a[4] if is_instance_valid(a[4]) else null
			var w: AudioStreamPlayer3D = b[4] if is_instance_valid(b[4]) else null
			if v != null and w != null and [v.bus, v.unit_size, v.max_distance, v.attenuation_model, v.max_db] != [w.bus, w.unit_size, w.max_distance, w.attenuation_model, w.max_db]:
				why.append("heard further or less far")
		check(why.is_empty(), "...%s: the same thuds%s" % [name, "" if why.is_empty() else " (%s)" % "; ".join(why)])
	if dusts[r].is_empty():
		check(things.keys().all(func(n: String) -> bool: return dusts[n].is_empty()), "...and no dust, on any of them, as there is none at a real one")
		return true
	for name: String in things:
		if name == r or dusts[r].is_empty():
			continue
		var mine: Array = dusts[name]
		var ok := mine.size() == 1
		var said := "%d" % mine.size()
		if ok:
			var d: Array = mine[0]
			var a: Array = dusts[r][0]
			var off := (d[1] - start_of(name) as Vector3).distance_to(a[1] - start_of(r))
			var late: float = (d[0] - stirred(name)) - (a[0] - stirred(r))
			said = "%.2f m off, %.2f s late" % [off, late]
			ok = off < (0.45 if riding else 0.15) and absf(late) < slack(name) + longest and (d[2] as Vector3).is_equal_approx(a[2])
		check(ok, "...%s: the same dust (%s)" % [name, said])
	return true


# What they stood on is shoved out from under them: down they come, and thud. (No word goes out for that: their own game lets them fall.)
func _from_under() -> void:
	# (the crate under each thuds as well, and is a thing of its own; the second stops half way: off it they tip, as prop_settle.gd works it out)
	for c: Array in [["a stack of books, the crate under it shoved away", "books", 0.0, 9.0, 2.5], ["a crate on a crate that is pushed and stops half way", "crate", -0.22, 4.8, 4.5]]:
		for go in GOES:
			var at := Vector3(-4, 0, 0)
			for z: float in LANES.values():
				under.append(real("crate", at + Vector3(0, 0, z)))
			await frames(5)
			await ready_up(c[1], at + Vector3(c[2], PropLib.height("crate"), 0))
			for u: Node3D in under:
				main.bump(u, Vector3(c[3], 0, 0), null)
			await create_timer(c[4]).timeout
			var done := _compare(c[0], go)
			for u in under:
				u.queue_free()
			under.clear()
			await put_away()
			if done:
				break


# Another prop is in the way, and is knocked off by it (Dec 27: whoever listened lost track of it there, and heard nothing where a real one thuds).
func _others_in_the_way() -> void:
	physics_frame.connect(_where_ours_goes)
	# [what, as what, how far before the ledge, what is in the way, how far behind that, and to the side, the shove, how much later or sooner than a real one
	# it may be heard: the way down over an edge is worked out first, which takes one longer than the other]
	for c: Array in [
			["books that run into a barrel on their way down", "books", 0.499, "barrel", 0.845, -0.448, Vector3(5.298, 0, -0.870), 0.0],
			["a barrel that goes over against a crate", "barrel", 0.530, "crate", 0.845, -0.474, Vector3(7.383, 0, 1.005), 0.0],
			["a barrel that comes to rest on another, and tips off that", "barrel", 0.306, "barrel", 0.689, -0.153, Vector3(9.046, 0, -1.366), 0.3]]:
		for go in GOES:
			for z: float in LANES.values():
				under.append(real(c[3], Vector3(LEDGE + c[4], 0, z + c[5])))
			await frames(3)
			await ready_up(c[1], Vector3(LEDGE - c[2], 1, 0))
			shove(c[6])
			await create_timer(4.2).timeout   # (the last thud comes at 3.5 s, later on a busy PC)
			patient = c[7]
			var done := _compare(c[0], go)
			patient = 0.0
			for u in under:
				u.queue_free()
			under.clear()
			await put_away()
			if done:
				break
	physics_frame.disconnect(_where_ours_goes)


# (what lies there goes the same way on every screen that shows it: ours is the only one that is really pushed)
func _where_ours_goes() -> void:
	if under.size() == LANES.size() and is_instance_valid(under[2]):
		for i in [3, 4, 5]:
			under[i].global_transform = under[2].global_transform.translated(Vector3(0, 0, LANES.values()[i] - LANES.values()[2]))


# Shoved, and then on by himself: from there on nobody hears a thing of him, however he jumps and falls.
func _goes_on_himself() -> void:
	for go in GOES:
		await ready_up("crate", Vector3(LEDGE - 3.0, 1, 0))
		shove(Vector3(5.2, 0, 0))
		await create_timer(0.15).timeout
		for input: Dictionary in [{"dir": Vector2(1, 0), "run": true}, {"dir": Vector2(1, 0), "run": true, "jump": true}, {"dir": Vector2(1, 0), "run": true}, {"dir": Vector2(0, 1), "jump": true}, {"dir": Vector2(0, -1)}]:
			player.test_input = input
			await create_timer(0.5).timeout
		player.test_input = {}
		await create_timer(0.8).timeout
		var fell := went("another screen", INF).y
		var said := ["their own screen", "the host's screen", "another screen", "another on a bad line"].map(func(n: String) -> int: return heard[n].size() + dusts[n].size())
		await put_away()
		if longest <= BUSY or go == GOES - 1:
			check(fell < -0.9 and said.max() == 0, "somebody shoved who then runs on off a ledge and jumps by himself makes no thud, on any screen (%s, %.1f m down)" % [said, -fell])
			return


# On a conveyor belt, one in each lane, they ride on as they go over, and go over its edge.
const BELT := 14.0      # x of its middle (clear of the walls)

func _on_a_belt() -> void:
	var belts := []
	for z: float in LANES.values():
		var r: Node3D = load("res://scripts/hollow_buildings.gd").make("conveyor_belt", 0)
		r.scale = Vector3(0.914, 1.0, 0.783)   # (as narrow as they come: what falls off one lies clear of the next)
		r.position = Vector3(BELT, 0, z - 1.0)
		main.world_root.add_child(r)
		belts.append(r)
	main._belts_in = INF   # (nothing is shoved off here but by us)
	await frames(5)
	for c: Array in [["a lamp knocked over on a belt", Vector3(5.2, 0, 0), -1.5], ["a lamp knocked off a belt", Vector3(0, 0, 5.2), 0.5], ["a lamp knocked off a belt before a bend", Vector3(0, 0, 5.2), 3.2]]:
		for go in GOES:
			await ready_up("lamp", Vector3(BELT - 2.0, belts[0].path.top, 0))
			begun = {}
			for i in 3000:   # (each as it comes by there)
				await physics_frame
				for name: String in things:
					var at: Vector3 = middle(things[name]) - Vector3(BELT + c[2], 0, LANES[name])
					if begun.has(name) or name in ["the host's screen", "another screen", "another on a bad line"] or at.x < 0.0 or at.x > 0.15 or absf(at.z) > 0.5:
						if name != "a practice bot" or begun.is_empty() or begun.has(name):   # (a bot stands there till it is shoved)
							continue
					if begun.is_empty():
						quiet()
					for n: String in ([name] if name != "their own screen" else [name, "the host's screen", "another screen", "another on a bad line"]):
						begun[n] = [here(), middle(things[name]) + Vector3(0, 0, LANES[n] - LANES[name])]   # (the others see them get there a little later)
					main.net = host if name != "a practice bot" else null
					main.bump(things[name] if name != "their own screen" else things["the host's screen"], c[1], null)
					main.net = null
				if begun.size() == things.size():
					break
			riding = true
			await create_timer(2.0).timeout
			var done := _compare(c[0], go)
			riding = false
			await put_away()
			if done:
				break
	for r in belts:
		r.free()


# A gate that swings is pushed by the real thing (the host's game) and by a player who looks like one (their own game), and not by the games that
# only listen for them; nor by a shove that it might have been, tried out there, when they only walked off.
func _at_a_gate() -> void:
	for shoved: bool in [true, false]:
		await ready_up("crate", Vector3(GATE, 0, 0))
		var gates := {}
		for name: String in LANES:
			gates[name] = load("res://scripts/door_leaf.gd").find(self, Vector3(GATE, 0, LANES[name] + PropLib.dims("crate").z * 0.5 + 0.15))
		for i in 1200:   # (all shut)
			if gates.values().all(func(g) -> bool: return g.way == 0 and g._due.is_empty() and g._at == 0.0):
				break
			await physics_frame
		var push := Vector3(0, 0, 8.3)
		if shoved:
			shove(push)
		else:
			main.net = host
			main._tell_shove(things["the host's screen"], push)
			main.net = null
			await frames(10)
			var away: Vector3 = player.move_basis().inverse() * Vector3(0, 0, -1)
			player.test_input = {"dir": Vector2(away.x, away.z)}
		var stirs := {}
		for i in 90:
			await physics_frame
			if i == 25:   # (not as far as the next gate)
				player.test_input = {}
			for name: String in LANES:
				if gates[name].way != 0 or not gates[name]._due.is_empty() or gates[name]._at != 0.0:
					stirs[name] = true
		if shoved:
			check(stirs.size() == 3 and stirs.has("a real prop") and stirs.has("a practice bot") and stirs.has("their own screen"), "a crate shoved into a gate opens it, a real one, a bot and a player in their own game, and nobody who only watches does (%s)" % ", ".join(stirs.keys()))
		else:
			check(gates.values().all(func(g) -> bool: return g != null) and went("another screen", INF).z < -0.5 and stirs.is_empty(), "word of a shove, and they walk off by themselves: the gate beside them stays shut (%.1f m, %s)" % [went("another screen", INF).z, ", ".join(stirs.keys())])
		await put_away()


# Walking, jumping and falling by themselves nobody thuds, on any screen, as ever.
func _by_themselves() -> void:
	for go in GOES:
		await ready_up("crate", Vector3(LEDGE - 1.5, 1, 0))
		for input: Dictionary in [{"dir": Vector2(1, 0), "run": true}, {}, {"dir": Vector2(0, 1), "jump": true}, {"dir": Vector2(0, -1)}, {"dir": Vector2(1, 0), "run": true, "jump": true}, {"dir": Vector2(1, 0), "run": true}, {}]:
			player.test_input = input
			await create_timer(0.7).timeout
		player.test_input = {}
		await create_timer(0.8).timeout
		var far := went("another screen", INF).length()
		var n := 0
		for name: String in things:
			n += heard[name].size() + dusts[name].size()
		await put_away()
		if longest <= BUSY or go == GOES - 1:
			check(far > 2.0 and went("another screen", INF).y < -0.9 and n == 0, "somebody disguised who walks off a ledge, jumps about and runs into a wall by himself makes no thud and no dust (%.1f m on, %d)" % [far, n])
			return


# Balls come down by themselves as well (Dec 29: bounce.gd): after a jump, or off a ledge. Then everybody sees them on the floor at every touch, never
# in it, and hears each touch, as loud as the real one's and as often. A real ball, and a bot's, are let go where the player's own jump ends.
func _balls() -> void:
	for c: Array in [["sport_basketball", "sport_basketball"], ["sport_tennis_ball", "sport_tennis_ball"], ["sport_volleyball", "sport_volleyball"], ["sport_beachball", "sport_beachball"], ["sport_pickleball", "sport_pickleball"]]:
		await _ball("%s, a jump" % c[0], c[0], Vector3(-4, 0, 0), func() -> void:
			player.test_input = {"jump": true}
			await frames(2)
			player.test_input = {}
			while player.velocity.y > 0.0:
				await physics_frame)


# (and off a ledge, into a wall further on)
func _balls_off_things() -> void:
	for c: String in ["sport_basketball", "sport_beachball"]:
		await _ball("%s, off a ledge" % c, c, Vector3(LEDGE - 1.2, 1, 0), _over_the_ledge)
	sent_out = true
	for c: String in ["sport_basketball", "sport_beachball"]:
		await _ball("a decoy: %s, comes down" % c, c, Vector3(-4, 0, 0), _over_the_ledge)
	sent_out = false


# (with a key held all the while, there and back)
func _balls_on_the_run() -> void:
	await _ball("sport_basketball, a jump on the run", "sport_basketball", Vector3(-8, 0, 0), func() -> void:
		player.test_input = {"dir": Vector2(1, 0), "jump": true}
		await frames(2)
		player.test_input = {"dir": Vector2(1, 0)}
		for i in 130:
			await physics_frame
			if player.global_position.x > 0.0:
				player.test_input = {"dir": Vector2(-1, 0)}, false)


func _over_the_ledge() -> void:
	if sent_out:
		me.global_position.y = 1.4   # (one that is sent off it stays where it lands: test_ball_bounce)
	else:
		player.test_input = {"dir": Vector2(1, 0)}
	for i in 200:
		await physics_frame
		if not me.is_on_floor():
			break
	player.test_input = {}
	for i in 40:
		if me._shove != null:
			break
		await physics_frame


# How low each thud finds it: the lowest it is drawn within a moment of it (m over the floor), with how hard the ground was hit.
func _foot(name: String, type: String, t: float) -> float:
	var low := INF
	for w: Array in ways[name]:
		if absf(w[0] - t) < 0.03 + longest:
			low = minf(low, w[1].y - PropLib.height(type) * 0.5)
	return low


func _ball(what: String, type: String, at: Vector3, lets_go: Callable, beside_a_real_one := true) -> void:
	for go in GOES:
		await ready_up(type, at)
		words = {}
		if not process_frame.is_connected(_hear_words):
			process_frame.connect(_hear_words)
		await lets_go.call()
		if beside_a_real_one:   # (from here on they all go the same way, each in its lane)
			var v: Vector3 = me._shove.speed() if me._shove != null else me.velocity
			for name: String in ["a real prop", "a practice bot"]:
				var n: Node3D = things[name]
				n.global_position = me.global_position + Vector3(0, 0, LANES[name] - MINE)
				var k := Knock.on(main, n, -1, name != "a real prop")
				k.hit(Vector3.ZERO)
				k.vel = v
		await create_timer(5.2).timeout
		var busy := longest > (0.035 if go < 3 else BUSY) and go < GOES - 1   # (so many thuds: on a busy PC one is easily missed)
		if busy:
			print("\n%s: once more (longest picture %.0f ms)" % [what, longest * 1000.0])
		else:
			_compare_balls(what, type, beside_a_real_one)
		await put_away()
		if not busy:
			return


var words := {}         # name -> [[when it was true, how high their foot was], ...] (as each screen was told)

func _hear_words() -> void:
	for name: String in ["the host's screen", "another screen", "another on a bad line"]:
		if not is_instance_valid(things.get(name)):
			continue
		for s: Array in things[name]._snaps:
			var got: Array = words.get_or_add(name, [])
			if got.is_empty() or s[0] > got[-1][0]:
				got.append([s[0], s[1].x, s[1].y, s[1].z, s[4]])


func _compare_balls(what: String, type: String, beside_a_real_one: bool) -> void:
	if "--words" in OS.get_cmdline_user_args():
		print("WORDS ", JSON.stringify([what, type, heard["their own screen"].map(func(h: Array) -> Array: return [h[0], h[1]]), words]))
	var r := "a real prop" if beside_a_real_one else "their own screen"
	print("\n%s (longest picture %.0f ms)" % [what, longest * 1000.0])
	var first := {}
	var lows := {}
	for name: String in things:
		var all: Array = heard[name]
		first[name] = all[0][0] if not all.is_empty() else 0.0
		lows[name] = [ways[name].map(func(w: Array) -> float: return w[1].y - PropLib.height(type) * 0.5).min(), all.map(func(h: Array) -> float: return _foot(name, type, h[0]))]
		print("  %-22s %s | lowest %.0f mm, at each thud %s mm" % [name, ", ".join(all.map(func(h: Array) -> String: return "%.2f s %.1f dB" % [h[0] - first[name], h[1]])), lows[name][0] * 1000.0, lows[name][1].map(func(y: float) -> int: return roundi(y * 1000.0))])
	for name: String in things:   # (when they set off here and there: by all of it, not only by the first thud, which may come late on a bad line)
		if heard[name].size() == heard[r].size() and name != r and not heard[r].is_empty():
			var by := range(heard[r].size()).map(func(i: int) -> float: return heard[name][i][0] - heard[r][i][0] + first[r])
			by.sort()
			first[name] = by[by.size() / 2]
	check(heard[r].size() >= 3, "%s: heard as it touches the floor, again and again (%d thuds)" % [what, heard[r].size()])
	for name: String in things:
		if name == r or not beside_a_real_one and name in ["a real prop", "a practice bot"]:
			continue
		var why := []
		if heard[name].size() != heard[r].size():
			why.append("%d thuds, %d there" % [heard[name].size(), heard[r].size()])
		for i in mini(heard[name].size(), heard[r].size()):
			var a: Array = heard[r][i]
			var b: Array = heard[name][i]
			if absf((b[0] - first[name]) - (a[0] - first[r])) > slack(name) + longest:
				why.append("the %d. %.2f s late" % [i + 1, (b[0] - first[name]) - (a[0] - first[r])])
			if absf(a[1] - b[1]) > 1.0:
				why.append("the %d. %.1f dB louder" % [i + 1, b[1] - a[1]])
			if b[3] > 0.2:
				why.append("the %d. from %.2f m off" % [i + 1, b[3]])
		check(why.is_empty(), "...%s: the same thuds%s" % [name, "" if why.is_empty() else " (%s)" % "; ".join(why)])
		check(lows[name][0] > -0.01 and lows[name][1].all(func(y: float) -> bool: return y < (0.07 if name != "another on a bad line" else 0.15) + maxf(longest - 1.0 / 60.0, 0.0) * 3.0), "...and it is seen on the floor at every one of them, and never in it (%.0f mm at the lowest, %.0f at most as it touches)" % [lows[name][0] * 1000.0, (lows[name][1].max() if not lows[name][1].is_empty() else 0.0) * 1000.0])


# Somebody invisible is not heard by the angels either, and they get no word of it.
func _unseen() -> void:
	await ready_up("lamp", Vector3(-4, 0, 0))
	host.peers[PLAYER]["vanish_until"] = host.now() + 6.0
	for g: Node in [host, games[0][0], games[1][0]]:
		copy_of(g).vanish(6.0)
	await frames(40)
	told.clear()
	quiet()
	main.net = host
	main._shove_disguise(things["the host's screen"], Vector3(5.2, 0, 0))
	main.net = null
	await create_timer(1.6).timeout
	var n: int = heard["the host's screen"].size() + heard["another screen"].size() + heard["another on a bad line"].size() + dusts["another screen"].size() + dusts["another on a bad line"].size()
	check(heard["their own screen"].size() == 1 and n == 0 and told.is_empty(), "somebody invisible who is knocked over is heard by himself alone (%d), and nobody is told (%d, %s)" % [heard["their own screen"].size(), n, told])
	host.peers[PLAYER]["vanish_until"] = 0.0
	for g: Node in [host, games[0][0], games[1][0]]:
		copy_of(g).show_again()
	await put_away()


# What goes out about a shove is the same for a real prop and for somebody disguised: where, and how hard.
func _words() -> void:
	await ready_up("crate", Vector3(-4, 0, 0))
	told.clear()
	var push := Vector3(4.0, 0, 0)
	main.net = host
	main.knock_prop(things["a real prop"].get_meta("prop_index"), push)
	await frames(3)
	var of_real: Array = told.filter(func(m: Array) -> bool: return m[0] == "shoved")
	told.clear()
	main._shove_disguise(things["the host's screen"], push)
	await frames(3)
	main.net = null
	var of_them := told.duplicate()
	check(of_real.size() == 1 and of_them.size() == 1 and of_real[0][0] == of_them[0][0] and of_real[0][1].map(func(v) -> int: return typeof(v)) == of_them[0][1].map(func(v) -> int: return typeof(v)) and of_real[0][1][1] == of_them[0][1][1],
			"word of a shove is the same for a real prop and for somebody disguised: where, and how hard (%s, %s)" % [of_real, of_them])
	check(of_them.size() == 1 and of_them[0][1].all(func(v) -> bool: return v is Vector3), "...with nothing in it that says who, or what")
	await create_timer(1.0).timeout
	await put_away()
