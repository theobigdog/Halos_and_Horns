# Testing only (tests/test_decoy_net.sh, --decoy-probe): what the bots of that match do on tests/test_decoy_row.json, by the hunt's own
# clock, and what each game sees of it. Abe, a demon, hosts; Ben is a demon who joined, Cal an angel who joined. Each demon sends out a
# decoy that stands beside the real thing: Abe's is a crate, Ben's a barrel.
#   real:     Abe is in the place of a barrel a crate lies on, and slides out from under it
#   into:     a crate is knocked into the real barrel and into Ben's decoy, the same way at the same moment
#   host:     the host shoves all four of them
#   angel:    Cal runs into them (his own game says so, as if he had)
#   shuts, opens: three doors: nobody in the first, Ben in the second and Abe in the third, both invisible
#   disguise: Ben, a crate, lies on Abe the barrel, who slides out from under him as he did under the real one
#   walk:     each demon walks into something, and his decoy beside him into another: Abe and his, crates, into crates; Ben and his, barrels, into books
#   pass:     an oven, Abe, Ben and Ben's decoy as ovens, each shoved into a crate as hard as an angel can: that goes as far
#   own:      Abe's decoy walks into real books, Ben's into Ben, who looks like some
#   plates:   then each of the two walks back, over a pressure plate
#   edge:     Ben, a barrel, his decoy and Abe's walk to an edge and stop with their middle past it: down they go
#   foot:     each demon, a crate, uses the skill as a player does, aimed at the foot of a wall: out comes a bench, its long side to the wall
extends RefCounted

const InItsPlace = preload("res://tests/in_its_place.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const DoorLeaf = preload("res://scripts/door_leaf.gd")
const Tell = preload("res://tests/tell_probe.gd")
const Power = preload("res://scripts/power_links.gd")

const HUNT := 74.0           # (as test_decoy_net.sh starts it: a guest isn't told how long the hunt was to be)
const X := -12.0
const CRATES := [-3.0, -1.4]     # z of the real crate and of Abe's decoy...
const BARRELS := [1.4, 3.0]      # ...of the real barrel and of Ben's
const DOORS := [4.0, 9.0, 14.0]
const STACK := Vector3(8, 0, 12)     # the map's barrel with a crate on it...
const AGAIN := Vector3(8, 0, 17)     # ...and where Ben lies on Abe
const SLIDE := 1.2           # m/s, for...
const SLIDES := 2.5          # ...so many s
const OVEN := "restaurant/oven"     # (heavy, and as wide as it is: it slides into a crate harder than anybody can run into one, and doesn't fall onto it first. Fridges were like that till Dec 28)
const WALK := [Vector3(-18, 0, 8), Vector3(-18, 0, 10.5), Vector3(-18, 0, 13), Vector3(-18, 0, 15.5)]      # Abe, his decoy, Ben, his: each 2.5 m from what he walks into
const PASS := [Vector3(-16, 0, -10.5), Vector3(-16, 0, -13), Vector3(-16, 0, -15.5)]      # Abe, Ben and his decoy, beside the real one
const OWN := [Vector3(-18, 0, 18.5), Vector3(-18, 0, 21), Vector3(-15.5, 0, 21)]          # Abe's decoy, Ben's, and Ben
const EDGE := [Vector3(-3, 0.9, -11), Vector3(-3, 0.9, -13.5), Vector3(-3, 0.9, -16)]     # Ben, his decoy, Abe's: up on a block that ends at...
const EDGE_X := -1.0
const FOOT := [Vector3(14, 0, -8), Vector3(14, 0, -14)]      # where Abe and Ben stand, looking along x at...
const FACE := 17.8           # ...the face of a wall
const WALKS := 0.75          # s they walk
const LOOKS := {             # what -> [from, to (s into the hunt), {who: number of the prop, or [form, near where]}]
	"lies": [2.0, 7.0, {"real crate": 5}],
	"into": [2.0, 5.4, {"real barrel": 1, "disguise barrel": ["barrel", Vector3(X, 0, 3)], "real crate": 2, "disguise crate": 3}],
	"host": [5.5, 9.4, {"real barrel": 1, "disguise barrel": ["barrel", Vector3(X, 0, 3)], "real crate": 0, "disguise crate": ["crate", Vector3(X, 0, -1.4)]}],
	"angel": [9.5, 14.0, {"real barrel": 1, "disguise barrel": ["barrel", Vector3(X + 1.5, 0, 3)], "real crate": 0, "disguise crate": ["crate", Vector3(X + 1.5, 0, -1.4)]}],
	"lies ": [28.5, 33.5, {"disguise crate": ["crate", AGAIN + Vector3.UP]}],
	"walk": [37.0, 41.0, {"real Abe": ["crate", WALK[0]], "disguise Abe": ["crate", WALK[1]], "real crate": 6, "disguise crate": 7,
			"real Ben": ["barrel", WALK[2]], "disguise Ben": ["barrel", WALK[3]], "real books": 8, "disguise books": 9}],
	"pass": [44.5, 48.5, {"real oven": 10, "Abe oven": [OVEN, PASS[0]], "Ben oven": [OVEN, PASS[1]], "decoy oven": [OVEN, PASS[2]],
			"real crate": 11, "Abe crate": 12, "Ben crate": 13, "decoy crate": 14}],
	"edge": [63.0, 66.6, {"real Ben": ["barrel", EDGE[0]], "disguise Ben": ["barrel", EDGE[1]], "disguise Abe": ["barrel", EDGE[2]]}],
	"foot": [68.6, 72.5, {"disguise Abe": ["bench", Vector3(FACE - 0.6, 0, FOOT[0].z)], "disguise Ben": ["bench", Vector3(FACE - 0.6, 0, FOOT[1].z)]}],
	"own": [52.5, 56.5, {"real books": 15, "disguise books": ["books", OWN[2]]}],
}
const SWINGS := {"shuts": [17.5, 20.0], "opens": [20.9, 23.0]}

var main
var _done := {}
var _seen := {}      # "into real crate" -> [[s, Transform3D], ...]
var _them := {}      # the same -> who that is on this screen
var _doors := {}     # "shuts" -> [[s, how far each stands open, where we are], ...]
var _tell := Tell.new()


func _once(what: String, now: bool) -> bool:
	if not now or _done.has(what):
		return false
	_done[what] = true
	return true


func step(p) -> void:
	p.test_input = {}
	var t: float = -main.time_left if main.state != main.State.HUNTING else HUNT - main.time_left
	_watch(p, t)
	if not main.net.is_host and t > -3.5 and _once("taken", main.props.size() > 4):
		main._set_prop_taken(4)   # (Abe has its place)
	if main.net.is_host:
		_host(p, t)
	if main.role == "demon":
		_demon(p, t)
	elif _once("angel", t > 10.7):
		for who: String in LOOKS["angel"][2]:
			main._on_player_bumped(_them.get("angel " + who), Vector3(8.3, 0, 0))


func _demon(p, t: float) -> void:
	var abe: bool = main.net.is_host
	if _once("hide", t > -6.0) and not abe:
		p.force_possess("barrel")
	if abe and _once("take", t > -4.0):
		InItsPlace.put(main, 4)
	if _once("decoy", t > 0.6):
		_face(p)
		var form := "crate" if abe else "barrel"
		p.skill_used.emit("minion", p.global_position, Vector3.FORWARD, Vector3(X, 0.05, CRATES[1] if abe else BARRELS[1]), PropLib.type_names().find(form))
		p.minion._fidget_timer = INF
		p.minion.rotation.y = 0.0
	if not abe and _once("crate", t > 25.0):
		p.force_possess("crate")
	if t > 34.0:
		_walkers(p, t, abe)
	elif t > 1.0:
		_face(p)
	if abe:
		for from: Array in [[3.0, STACK], [29.5, AGAIN]]:
			if t > from[0] and t < from[0] + SLIDES + 0.2:
				p.global_position.x = from[1].x + SLIDE * minf(t - from[0], SLIDES)


func _face(p, turn := 0.0) -> void:
	p.visual_root.rotation.y = turn
	p.rotation.y = 0.0


# The three later ones: they look like this from then, and send their decoy out there.
func _walkers(p, t: float, abe: bool) -> void:
	if _once("walkers", t > 34.4):
		p.force_possess("crate" if abe else "barrel")
	if _once("walkers' decoys", t > 35.4):
		_send_out(p, "crate" if abe else "barrel", WALK[1 if abe else 3])
	if _once("ovens", t > 41.6):
		p.force_possess(OVEN)
	if _once("an oven of a decoy", t > 42.6) and not abe:
		_send_out(p, OVEN, PASS[2], 0.0)
	if _once("books", t > 49.2) and not abe:
		p.force_possess("books")
	if _once("the last decoys", t > 50.2):
		_send_out(p, "crate", OWN[0 if abe else 1])
	var walking := t > 38.0 and t < 38.0 + WALKS
	if walking:
		p.test_input = {"dir": Vector2(1, 0)}
		p.pivot.rotation.y = 0.0
	elif t < 38.0 or t > 41.0 and t < 66.9:
		_face(p, -PI / 2.0 if t < 41.0 else 0.0)
	if _once("over the plates", t > 56.8) and is_instance_valid(p.minion):
		p.minion.walk_to(Vector3(-21.6, 0, p.minion.global_position.z))
	_to_the_edge(p, t, abe)
	for from: float in [38.0, 53.5]:
		if _once("off at %.0f" % from, t > from) and is_instance_valid(p.minion):
			p.minion.walk_to(p.minion.global_position + Vector3(40, 0, 0))
			if from > 50.0:   # (one touch and no more: over a slow line a guest's leans on it till the host's word comes, and shoves it again, real or not)
				var m = p.minion
				m.bumped.connect(func(_thing: Node, _push: Vector3) -> void:
					m.stop()
					m._fidget_timer = INF)
		if _once("stop at %.0f" % from, t > from + WALKS) and is_instance_valid(p.minion):
			p.minion.stop()
			p.minion._fidget_timer = INF


# Down to the wall's foot with the crosshair, and Q.
func _to_the_foot(p, t: float, abe: bool) -> void:
	if _once("crates again", t > 67.2):
		p.force_possess("crate")
	if t < 67.6 or _done.has("sent there"):
		return
	var to: Vector3 = Vector3(FACE, 0.3, FOOT[0 if abe else 1].z) - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.visual_root.rotation.y = -p.rotation.y
	p.pivot.rotation = Vector3(atan2(to.y, Vector2(to.x, to.z).length()), 0, 0)
	if t > 68.2:
		_done["sent there"] = true
		p.pick_minion_form = func() -> String: return "bench"
		p.hatred = 100.0
		p.skill_cd.clear()
		var went: bool = p.use_skill(p.loadout["demon"].find("minion"))
		print("foot-sent %s %.3v" % [went, p.minion.global_position if is_instance_valid(p.minion) else Vector3.ZERO])
		if is_instance_valid(p.minion):
			p.minion._fidget_timer = INF


# How each bench stood on this screen, first to last: its lowest, and how far it reached toward the wall.
func _said_foot() -> void:
	for who: String in LOOKS["foot"][2]:
		var low := INF
		var far := -INF
		var end := Vector3.ZERO
		var d := PropLib.dims("bench") * 0.5
		for s: Array in _seen.get("foot " + who, []):
			var b: Basis = (s[1] as Transform3D).basis
			end = (s[1] as Transform3D).origin
			low = minf(low, end.y - absf(b.x.y) * d.x - absf(b.y.y) * d.y - absf(b.z.y) * d.z)
			far = maxf(far, end.x + absf(b.x.x) * d.x + absf(b.y.x) * d.y + absf(b.z.x) * d.z)
		print("foot-seen %s low %.3f into %.3f at %.3f %.3f %.3f looks %d" % [who.trim_prefix("disguise "), low, far - FACE, end.x, end.y, end.z, _seen.get("foot " + who, []).size()])


func _to_the_edge(p, t: float, abe: bool) -> void:
	if _once("up there", t > 60.9) and not abe:
		p.force_possess("barrel")
	if _once("decoys up there", t > 61.6):
		_send_out(p, "barrel", EDGE[2 if abe else 1])
	if t > 66.9:
		_to_the_foot(p, t, abe)
	if t < 63.6 or t > 66.9:
		return
	var stops: float = EDGE_X + PropLib.half_width("barrel") * 0.5 - pow(PropLib.speed("barrel"), 2.0) / 70.0
	if not abe and not _done.has("he stops"):
		p.pivot.rotation.y = 0.0
		if p.global_position.x < stops:
			p.test_input = {"dir": Vector2(1, 0)}
		else:
			_done["he stops"] = true
	if is_instance_valid(p.minion):
		if _once("its walk", true):
			p.minion.walk_to(p.minion.global_position + Vector3(40, 0, 0))
		if p.minion.global_position.x > stops and _once("it stops", true):
			p.minion.stop()
			p.minion._fidget_timer = INF


func _send_out(p, form: String, at: Vector3, turn := -PI / 2.0) -> void:
	p.skill_used.emit("minion", p.global_position, Vector3.FORWARD, at + Vector3.UP * 0.05, PropLib.type_names().find(form))
	p.minion._fidget_timer = INF
	p.minion.rotation.y = turn


func _host(p, t: float) -> void:
	var ben := 0
	var cal := 0
	for id: int in main.net.peers:
		if main.net.peers[id]["name"] == "Ben":
			ben = id
		elif main.net.peers[id]["name"] == "Cal":
			cal = id
	var mass: float = PropLib.shove_mass("crate")
	if _once("beside the stack", t > -6.0):
		main.net.teleport_player(1, STACK + Vector3(0, 0, 2.0))
	if _once("knock", t > 3.0):
		for i: int in [2, 3]:
			main.knock_prop(i, Vector3(6.0, 0, 0) * mass)
	if _once("shove", t > 6.6):
		for who: String in LOOKS["host"][2]:
			main.bump(_them.get("host " + who), Vector3(8.3, 0, 0), null)
	if _once("Cal among them", t > 9.0):
		main.net.teleport_player(cal, Vector3(X + 1.5, 0, 0.0))
	if _once("open", t > 14.5):
		_work()
	var leaf: Array = _door(0).leaves[0]
	var mid: Vector3 = Transform3D(Basis(Vector3.UP, float(leaf[1]) * 0.6), (leaf[0] as Node3D).position) * (leaf[2] as Vector3)
	if _once("in the doorways", t > 16.0):
		main.net.teleport_player(ben, Vector3(DOORS[1], 0, signf(mid.z) * 0.15))
		main.net.teleport_player(1, Vector3(DOORS[2], 0, signf(mid.z) * 0.15))
	if _once("vanish", t > 16.8):
		for id: int in [ben, 1]:
			main.give_powerup(id, "vanish", Vector3.ZERO)
	if _once("shut", t > 18.0):
		_work()
	if _once("behind the doors", t > 20.1):
		for i in [1, 2]:
			main.net.teleport_player([0, ben, 1][i], Vector3(DOORS[i] + mid.x, 0, signf(mid.z) * maxf(absf(mid.z), 1.0)))
	if _once("open again", t > 21.4):
		_work()
	if _once("away", t > 23.2):
		main.net.teleport_player(ben, Vector3(12, 0, 17))
		main.net.teleport_player(1, AGAIN)
	if _once("onto him", t > 26.5):
		main.net.teleport_player(ben, AGAIN + Vector3.UP * PropLib.height("barrel"))
	_place_them(ben, cal, t)


# The later three: who is where, and the hard shove (an angel's, and he runs as fast as they can: 10 m/s).
func _place_them(ben: int, cal: int, t: float) -> void:
	for e: Array in [[33.8, WALK[0], WALK[2]], [41.2, PASS[0], PASS[1]], [48.8, Vector3(-10, 0, 14), OWN[2]], [60.4, Vector3(-3, 0.9, -18.5), EDGE[0]], [66.8, FOOT[0], FOOT[1]]]:
		if _once("places at %.0f" % e[0], t > e[0]):
			main.net.teleport_player(1, e[1])
			main.net.teleport_player(ben, e[2])
			for id: int in [1, ben]:
				main.net._minion_gone(id, true)   # (one at a time: sent out beside the last one, the new one goes with that)
	if _once("hard", t > 45.5):
		for who: String in LOOKS["pass"][2]:
			if who.ends_with("oven"):
				main.bump(_them.get("pass " + who), Vector3(10.0, 0, 0), main.net.remotes.get(main.net.peers[cal]["eid"]))


func _door(i: int) -> Node:
	return DoorLeaf.find(main.get_tree(), Vector3(DOORS[i], 0, 0))


func _work() -> void:
	for i in 3:
		main.net.on_local_door(_door(i).key())


# Who looks like that here, nearest to there: somebody else, a decoy, or we ourselves.
func _who(p, form: String, at: Vector3) -> Node3D:
	var best: Node3D = null
	for n in main.net.remotes.values() + [p, p.minion]:
		if is_instance_valid(n) and str(n.possessed_type if n == p else n.form) == form and n.global_position.distance_to(at) < 1.2:
			if best == null or n.global_position.distance_to(at) < best.global_position.distance_to(at):
				best = n
	return best


# How it is drawn here: turned how, and where its middle is.
func _drawn(p, n: Node3D) -> Variant:
	var real := n.has_meta("prop_type")
	var look: Node3D = n.get_child(0) if real else (n._prop_visual() if n == p else (n.get("_look") if n.has_method("walk_to") else n.get("_visual")))
	if look == null:
		return null
	var type := str(n.get_meta("prop_type")) if real else str(n.possessed_type if n == p else n.form)
	var b := look.global_transform.basis.orthonormalized()
	var at := look.global_position + b * Vector3(0.0, PropLib.height(type) * 0.5, 0.0)
	if n == p:   # (our own screen draws us gliding between two steps)
		at -= n.global_transform.basis * n._smooth.position
	return Transform3D(b, at)


func _watch(p, t: float) -> void:
	var now := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)   # (not the wall clock: a busy PC stops a game for seconds)
	for what: String in LOOKS:
		var l: Array = LOOKS[what]
		if t > l[0] and t < l[1]:
			for who: String in l[2]:
				var key := what + " " + who
				if not is_instance_valid(_them.get(key)):
					_them[key] = main.props[l[2][who]] if l[2][who] is int else _who(p, l[2][who][0], l[2][who][1])
				var xf = _drawn(p, _them[key]) if _them[key] != null else null
				if xf != null:
					if not _seen.has(key):
						_seen[key] = []
					_seen[key].append([now, xf])
		elif t >= l[1] and _once("said " + what, true):
			if what == "foot":
				_said_foot()
				continue
			for who: String in l[2]:
				print("decoy-seen %s %s %s" % [what.strip_edges(), who, _tell._sum(_seen.get(what + " " + who, []))])
	for at: float in [56.6, 60.0]:
		if _once("plates at %.0f" % at, t > at):
			print("plates-seen %s Abe's %d Ben's %d" % ["before" if at < 57.0 else "after", Power.links[1]["count"], Power.links[2]["count"]])
	for what: String in SWINGS:
		if t > SWINGS[what][0] and t < SWINGS[what][1]:
			if not _doors.has(what):
				_doors[what] = []
			_doors[what].append([now, range(3).map(func(i: int) -> float: return _door(i)._t), p.global_position])
		elif t >= SWINGS[what][1] and _once("said " + what, true):
			_say_doors(p, what)


# Each door: how far open at last, how long it took to get there (from when the first of them stirred), whether it is solid, what it creaks with going
# that way; and how far we were moved.
func _say_doors(_p, what: String) -> void:
	var seen: Array = _doors.get(what, [])
	if seen.is_empty():
		return
	var from := -1.0
	var till := [-1.0, -1.0, -1.0]
	for s: Array in seen:
		for i in 3:
			if absf(s[1][i] - seen[0][1][i]) > 0.001 and from < 0.0:
				from = s[0]
			if absf(s[1][i] - seen[-1][1][i]) > 0.001:
				till[i] = s[0]
	for i in 3:
		print("door-seen %s %s at %.3f after %.2f solid %s says %s" % [what, ["nobody", "Ben", "Abe"][i], seen[-1][1][i], till[i] - from, _door(i).get("solid"),
				_door(i)._voice(true).resource_path.get_file().get_basename()])
	print("door-moved %s %.3f" % [what, (seen[-1][2] as Vector3).distance_to(seen[0][2])])
