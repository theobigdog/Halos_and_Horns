# Testing only (tests/test_prop_tell_net.sh, --tell-probe): what the bots of that match do on tests/test_tell_row.json, by the
# round's own clock, and what each game sees of it. Ben, a demon who joined, hides as a barrel at x 6; a real one stands at x -6.
#   onto: the host knocks a crate up onto each, the same way at the same moment
#   off:  ...and shoves each barrel out from under its crate
#   into: another crate is knocked into each (z 8)
#   up, left: Ben takes over the map's barrel at (0, 2), on which a crate lies; and walks off from under it
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")

const HIDE := 42.0
const THERE := Vector3(6, 0, 0)      # where Ben is first...
const NEXT := Vector3(6, 0, 8)       # ...and then
# (each from well before it happens till well before the next thing does: on a busy PC one game's clock is up to a second behind
# or ahead of another's, and then he looked too late, when the disguise stood up again after "off")
const LOOKS := {                     # what -> [from, to (s into the round), {who: number of the prop, -1: Ben}]
	"onto": [5.4, 9.2, {"real crate": 0, "disguise crate": 2, "real barrel": 1, "disguise barrel": -1}],
	"off": [9.3, 13.0, {"real crate": 0, "disguise crate": 2, "real barrel": 1, "disguise barrel": -1}],
	"into": [21.2, 25.3, {"real crate": 3, "disguise crate": 5, "real barrel": 4, "disguise barrel": -1}],
	"up": [26.2, 29.8, {"map crate": 7}],
	"left": [29.9, 37.0, {"map crate": 7, "map barrel": -1}],
}

var main
var _done := {}
var _seen := {}      # "onto real crate" -> [[s, Transform3D], ...]


func _once(what: String, now: bool) -> bool:
	if not now or _done.has(what):
		return false
	_done[what] = true
	return true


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


# ...and on the very spot, facing as a barrel the map placed does.
func _stand(p, what: String, at: Vector3) -> void:
	if not _done.has(what) and _to(p, at):
		_done[what] = true
		p.global_position = Vector3(at.x, p.global_position.y, at.z)
		p.velocity = Vector3.ZERO
		p.visual_root.rotation.y = 0.0
		p.rotation.y = 0.0


func _ben() -> Node3D:
	if main.role == "demon":
		return main.player
	for r in main.net.remotes.values():
		if r.form == "barrel":
			return r
	return null


func step(p) -> void:
	p.test_input = {}
	var hunting: bool = main.state == main.State.HUNTING
	var t: float = HIDE - main.time_left if not hunting else HIDE + main.net.hunt_time - main.time_left
	_watch(t)
	if main.net.is_host:
		var mass: float = PropLib.shove_mass("crate")
		if _once("knock onto", t > 6.8):
			_say_where("before the first knock")
			for i: int in [0, 2]:
				main.knock_prop(i, Vector3(1.8, 7.0, 0.0) * mass)
		if _once("shove", t > 10.7) and _ben() != null:
			for n: Node3D in [main.props[1], _ben()]:
				main.bump(n, Vector3(8.3, 0.0, 0.0), null)
		if _once("knock into", t > 22.5):
			_say_where("before the second")
			for i: int in [3, 5]:
				main.knock_prop(i, Vector3(6.0, 0.0, 0.0) * mass)
	elif main.role == "demon":
		if _once("hide", t > 2.0):
			p.force_possess("barrel")
		if t > 2.5 and t < 5.2:
			_stand(p, "there", THERE)
		if _once("up again", t > 14.2):   # (he lies on his side now, and the real one he is to be like stands)
			p.unpossess()
		if _once("hide again", t > 14.4):
			p.force_possess("barrel")
		elif t > 14.5 and t < 21.0:
			_stand(p, "next", NEXT)
		if _once("take", t > 26.5):
			p.skill_used.emit("possess", p.global_position, Vector3.FORWARD, main.props[6].global_position, 6)
		if t > 31.3 and t < 33.4:
			_to(p, Vector3(0, 0, -8))


func _say_where(when: String) -> void:
	if _ben() == null:
		print("tell-probe: nobody hides as a barrel")
	else:
		print("tell-probe: %s the disguise is at %s, turned %.0f" % [when, _ben().global_position.snapped(Vector3.ONE * 0.01), rad_to_deg(_ben().global_rotation.y)])


# How it is drawn here: turned how, and where its middle is.
func _drawn(i: int) -> Variant:
	var n: Node3D = main.props[i] if i >= 0 else _ben()
	if n == null:
		return null
	var look: Node3D = n.get_child(0) if i >= 0 else (n._prop_visual() if n == main.player else n.get("_visual"))
	if look == null:
		return null
	var b := look.global_transform.basis.orthonormalized()
	var at := look.global_position + b * Vector3(0.0, PropLib.height(str(n.get_meta("prop_type")) if i >= 0 else "barrel") * 0.5, 0.0)
	if n == main.player:   # (our own screen draws us gliding between two steps)
		at -= n.global_transform.basis * n._smooth.position
	return Transform3D(b, at)


func _watch(t: float) -> void:
	var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)   # (not the wall clock: a busy PC stops a game for seconds)
	for what: String in LOOKS:
		var l: Array = LOOKS[what]
		if t > l[0] and t < l[1]:
			for who: String in l[2]:
				var xf = _drawn(l[2][who])
				if xf != null:
					if not _seen.has(what + " " + who):
						_seen[what + " " + who] = []
					_seen[what + " " + who].append([now, xf])
		elif t >= l[1] and _once("said " + what, true):
			for who: String in l[2]:
				print("tell-seen %s %s %s" % [what, who, _sum(_seen.get(what + " " + who, []))])


# How far it went (x, y, z), how high at most, how long it took (from when it first stirred till it was within 5 mm of where
# it stayed), how far over it lies, and where that is.
func _sum(seen: Array) -> String:
	if seen.is_empty():
		return "nothing"
	var a: Transform3D = seen[0][1]
	var z: Transform3D = seen[-1][1]
	var top := 0.0
	var from := -1.0
	var till := -1.0
	for s: Array in seen:
		var at: Vector3 = (s[1] as Transform3D).origin
		top = maxf(top, at.y - a.origin.y)
		if from < 0.0 and at.distance_to(a.origin) > 0.005:
			from = s[0]
			till = from
		if from >= 0.0 and at.distance_to(z.origin) > 0.005:
			till = s[0]
	var d := z.origin - a.origin
	return "went %.3f %.3f %.3f top %.3f for %.2f over %.0f at %.3f %.3f %.3f" % [d.x, d.y, d.z, top, till - from, rad_to_deg(z.basis.y.angle_to(Vector3.UP)), z.origin.x, z.origin.y, z.origin.z]
