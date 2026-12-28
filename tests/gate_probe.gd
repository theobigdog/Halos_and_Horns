# Testing only (tests/test_gate_net.sh, --gate-probe): what the bots of that match do at the gates of tests/test_gate_row.json,
# by the round's own clock, and what each game sees the gates do.
#   Ben, a demon who joined, hides as a crate; the host knocks him and a real crate into a gate each, the same way at the same
#   moment; he stands behind a gate as a real one stands behind another, and the host opens both; he walks into a gate; he
#   asks the host for one he is nowhere near; and the host knocks his minion, a crate, into one as he did the real crate, while
#   he is far from it himself; before that, another of his walks through one, with him far off. Cal, an angel who joined, walks into one in the hunt. One stands open round a
#   crate from the start: that is what somebody who joins later must find.
extends RefCounted

const DoorLeaf = preload("res://scripts/door_leaf.gd")

const GATES := {"real": -6.0, "disguise": 0.0, "real-behind": -12.0, "disguise-behind": 6.0, "walked": 12.0, "far": 18.0, "held": -18.0, "decoy": -6.0, "strolled": 6.0}
const DECOY_Z := 12.0        # (that one stands by itself)
const HIDE := 36.0
const HUNT := 16.0           # (as test_gate_net.sh starts it: a guest isn't told how long the hunt was to be)

var main
var _done := {}
var _was := {}       # gate -> [which way, since when]
var _trace := {}     # gate -> where it was every tenth of a second since it first stirred
var _told := false


func _once(what: String, now: bool) -> bool:
	if not now or _done.has(what):
		return false
	_done[what] = true
	return true


func gate(n: String) -> Node:
	return DoorLeaf.find(main.get_tree(), Vector3(GATES[n], 0, DECOY_Z if n in ["decoy", "strolled"] else 0.0))


# Walk toward there. True once we are.
func _to(p, at: Vector3, near := 0.12) -> bool:
	var way: Vector3 = at - p.global_position
	way.y = 0.0
	if way.length() < near:
		p.test_input = {}
		return true
	p.rotation.y = atan2(-way.x, -way.z)
	p.test_input = {"dir": Vector2(0, -1)}
	return false


# ...and on the very spot, facing as a crate the map placed does. (A demon starts 1.5 m to one side or the other, by turns.)
func _stand(p, what: String, at: Vector3) -> void:
	if not _done.has(what) and _to(p, at):
		_done[what] = true
		p.global_position = Vector3(at.x, p.global_position.y, at.z)
		p.velocity = Vector3.ZERO
		p.visual_root.rotation.y = 0.0
		p.rotation.y = 0.0


func step(p) -> void:
	p.test_input = {}
	var hunting: bool = main.state == main.State.HUNTING
	var t: float = HIDE - main.time_left if not hunting else HIDE + HUNT - main.time_left
	_watch(t)
	if _once("slid", t > 11.0):
		print("gate-slid real crate to %.2f, disguise to %.2f" % [_crate_z(true), _crate_z(false)])
	if _once("stood", t > 18.8):
		print("gate-stands disguise crate at %s" % _crate(false).snapped(Vector3.ONE * 0.001))
	if main.net.is_host:
		if _once("held", t > 1.0):
			gate("held").worked(Vector3(GATES["held"], 0, -3))
		if _once("knock", t > 6.0):
			var demon: Node3D = null
			for r in main.net.remotes.values():
				if r.form == "crate":
					demon = r
			if demon == null:
				print("gate-probe: nobody hides as a crate")
			else:
				print("gate-probe: knocked, from (%.2f, %.2f) and (%.2f, %.2f)" % [main.props[0].global_position.x - GATES["real"], main.props[0].global_position.z,
						demon.global_position.x - GATES["disguise"], demon.global_position.z])
				var push: Vector3 = Vector3(0, 0, -12.0) * load("res://scripts/prop_library.gd").shove_mass("crate")
				main.bump(main.props[0], push, null)
				main.bump(demon, push, null)
		if _once("behind", t > 19.0):
			for n: String in ["real-behind", "disguise-behind"]:
				gate(n).worked(Vector3(GATES[n], 0, -3))
		if _once("strolled off", t > 40.5):   # (the one that walked goes, before Ben sends out the next)
			for owner: int in main.net.minions.keys():
				main.net._minion_gone(owner, true)
		if _once("knock the decoy", t > 43.0):
			for owner: int in main.net.minions:
				var m: Dictionary = main.net.minions[owner]
				print("gate-probe: knocked the decoy, %.1f m from whoever sent it" % (m["pos"] as Vector3).distance_to(main.net.peers[owner]["pos"]))
				main.bump(main.net.remotes[m["eid"]], Vector3(0, 0, -12.0) * load("res://scripts/prop_library.gd").shove_mass("crate"), null)
	elif main.role == "demon":
		if _once("hide", t > 2.0):
			p.force_possess("crate")
		if t > 2.5 and t < 5.5:
			_stand(p, "in front", Vector3(GATES["disguise"] + 0.1, 0, 1.3))
		if t > 12.0 and t < 18.5:
			if _done.has("round") or _to(p, Vector3(GATES["disguise-behind"] + 0.4, 0, 2.2), 0.3):
				_done["round"] = true
				_stand(p, "behind", Vector3(GATES["disguise-behind"] + 0.4, 0, 0.75))
		elif t > 25.0 and t < 30.0:
			if _done.has("round2") or _to(p, Vector3(GATES["walked"], 0, 2.2), 0.3):
				_done["round2"] = true
				_to(p, Vector3(GATES["walked"], 0, -3.0))
		if _once("ask", t > 31.0):
			print("gate-probe: asking for one %.1f m off" % p.global_position.distance_to(Vector3(GATES["far"], 0, 0)))
			main.net.on_local_swing(gate("far").key())
		if _once("stroller", t > 37.0):
			p.skill_used.emit("minion", p.global_position, Vector3.FORWARD, Vector3(GATES["strolled"] + 0.1, 0.05, DECOY_Z + 2.4), load("res://scripts/prop_library.gd").type_names().find("crate"))
			p.minion._fidget_timer = INF
			p.minion._hop_timer = INF
			p.minion.rotation.y = 0.0
		if _once("strolls", t > 37.8) and is_instance_valid(p.minion):
			print("gate-probe: his minion walks, %.1f m from him" % p.global_position.distance_to(p.minion.global_position))
			p.minion.walk_to(Vector3(GATES["strolled"] + 0.1, 0, DECOY_Z - 4.0))
		if _once("strolled through", t > 40.2) and is_instance_valid(p.minion):
			print("gate-probe: his minion got to %.1f" % (p.minion.global_position.z - DECOY_Z))
		if _once("decoy", t > 41.0):
			p.skill_used.emit("minion", p.global_position, Vector3.FORWARD, Vector3(GATES["decoy"] + 0.1, 0.05, DECOY_Z + 1.3), load("res://scripts/prop_library.gd").type_names().find("crate"))
			p.minion._fidget_timer = INF
			p.minion.rotation.y = 0.0
	elif hunting and main.name_edit.text == "Cal":
		if _done.has("round") or _to(p, Vector3(GATES["walked"], 0, 2.6), 0.4):
			_done["round"] = true
			_to(p, Vector3(GATES["walked"], 0, -4.0), 0.4)
			if _once("through", p.global_position.z < -1.5):
				print("gate-probe: Cal is through")
	elif hunting and main.name_edit.text == "Late":   # (out of Cal's way: he walks straight on, and somebody who joins may start right in front of him)
		_to(p, Vector3(17, 0, 6), 0.4)


# Every change of a gate as this game sees it, and how it went each time it stirred.
func _watch(t: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not _told and t > 1.0 and gate("held") != null:
		_told = true
		main.get_tree().create_timer(2.5).timeout.connect(func() -> void:
			print("gate-first held way %d at %.2f" % [gate("held").way, gate("held")._at]))
	for n: String in GATES:
		var g := gate(n)
		if g == null:
			continue
		if _was.get(n, 0) != g.way:
			_was[n] = g.way
			print("gate-seen %s way %d" % [n, g.way])
		if not is_zero_approx(g._at) and not _trace.has(n):
			_trace[n] = [now, [], 0.0]
			if n in ["real", "disguise"]:   # (how far off the crate is as its gate begins to move: a gate that moves early would tell)
				print("gate-stirs %s crate at %.2f" % [n, _crate_z(n == "real")])
		if _trace.has(n):
			var tr: Array = _trace[n]
			tr[2] = maxf(tr[2], absf(g._at))
			while (tr[1] as Array).size() <= int((now - float(tr[0])) * 10.0):
				(tr[1] as Array).append("%.2f" % g._at)
			if is_zero_approx(g._at) and g.way == 0:
				print("gate-trace %s most %.2f way %s" % [n, tr[2], " ".join(tr[1])])
				_trace.erase(n)


# Where the knocked crate is drawn: the real one, or Ben.
func _crate(real: bool) -> Vector3:
	if real:
		return (main.props[0].get_child(0) as Node3D).global_position
	for r in main.net.remotes.values():
		if r.form == "crate":
			return (r.get("_visual") as Node3D).global_position
	return main.player.global_position


# ...how far in front of its gate.
func _crate_z(real: bool) -> float:
	return _crate(real).z
