# Testing only (tests/test_gate_net.sh, --gate-probe): what the bots of that match do at the gates of tests/test_gate_row.json,
# by the round's own clock, and what each game sees the gates do.
#   Ben, a demon who joined, hides as a crate; the host knocks him and a real crate into a gate each, the same way at the same
#   moment; he stands behind a gate as a real one stands behind another, and the host opens both; he walks into a gate; and he
#   asks the host for one he is nowhere near. Cal, an angel who joined, walks into one in the hunt. One stands open round a
#   crate from the start: that is what somebody who joins later must find.
extends RefCounted

const DoorLeaf = preload("res://scripts/door_leaf.gd")

const GATES := {"real": -6.0, "disguise": 0.0, "real-behind": -12.0, "disguise-behind": 6.0, "walked": 12.0, "far": 18.0, "held": -18.0}
const HIDE := 36.0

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
	return DoorLeaf.find(main.get_tree(), Vector3(GATES[n], 0, 0))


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


func step(p) -> void:
	p.test_input = {}
	var hunting: bool = main.state == main.State.HUNTING
	var t: float = HIDE - main.time_left if not hunting else HIDE + main.net.hunt_time - main.time_left
	_watch(t)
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
				print("gate-probe: knocked, from %.2f and %.2f" % [main.props[0].global_position.z, demon.global_position.z])
				var push := Vector3(0, 0, -12.0) * load("res://scripts/prop_library.gd").shove_mass("crate")
				main.bump(main.props[0], push, null)
				main.bump(demon, push, null)
		if _once("behind", t > 19.0):
			for n: String in ["real-behind", "disguise-behind"]:
				gate(n).worked(Vector3(GATES[n], 0, -3))
	elif main.role == "demon":
		if _once("hide", t > 2.0):
			p.force_possess("crate")
			p.visual_root.rotation.y = 0.0
			p.rotation.y = 0.0
		if t > 12.0 and t < 18.5:
			if _done.has("round") or _to(p, Vector3(GATES["disguise-behind"] + 0.4, 0, 2.2), 0.3):
				_done["round"] = true
				if not _done.has("there"):
					if _to(p, Vector3(GATES["disguise-behind"] + 0.4, 0, 0.75)):
						_done["there"] = true
		elif t > 25.0 and t < 30.0:
			if _done.has("round2") or _to(p, Vector3(GATES["walked"], 0, 2.2), 0.3):
				_done["round2"] = true
				_to(p, Vector3(GATES["walked"], 0, -3.0))
		if _once("ask", t > 31.0):
			print("gate-probe: asking for one %.1f m off" % p.global_position.distance_to(Vector3(GATES["far"], 0, 0)))
			main.net.on_local_swing(gate("far").key())
	elif hunting and main.name_edit.text == "Cal":
		if _done.has("round") or _to(p, Vector3(GATES["walked"], 0, 2.6), 0.4):
			_done["round"] = true
			_to(p, Vector3(GATES["walked"], 0, -4.0), 0.4)
			if _once("through", p.global_position.z < -1.5):
				print("gate-probe: Cal is through")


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


# How far in front of its gate the knocked crate is drawn: the real one, or Ben.
func _crate_z(real: bool) -> float:
	if real:
		return (main.props[0].get_child(0) as Node3D).global_position.z
	for r in main.net.remotes.values():
		if r.form == "crate":
			return (r.get("_visual") as Node3D).global_position.z
	return main.player.global_position.z
