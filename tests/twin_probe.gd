# Testing only (tests/test_twin_props_net.sh, --twin-probe): on tests/test_twin_row.json a demon who joined becomes one prop after
# another, each beside a real one, and every game says what it sees and hears of the two. The host's button (power_links.gd, the one
# way a real prop does its thing) works the real ones as he presses E. The last one he stays, for somebody who joins late.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const Animator = preload("res://scripts/prop_animator.gd")

const HIDE := 249.0
const FROM := 4.0
const EACH := 6.0
const POURS := 3.0   # (that much later comes the last one's turn: the button for the one before set the real tankard off too, and it pours for 5.4 s)
# (One button for all of them, so a chest stands shut, and the chair open, before his turn only after an even number of presses: not two of them in a row.)
const TYPES := ["sport_bicycle", "sport_tricycle", "clock_school_mounted", "clock_cuckoo_mounted", "clock_halo_mounted", "clock_horns_mounted",
		"clock_grandfather", "clock_mantel", "clock_castle", "clock_angel", "clock_coffin", "cutlery_fork@0.25",
		"toy_chest_blue", "toy_train", "toy_chest_pink", "pool_ducky_devil",
		"yard_chair_red", "laundry_sock_jar", "laundry_change", "pool_ball_sunset",
		"dungeon/chest", "restaurant/fridge_A", "med_dummy", "tool_box", "house_closet", "waiting_chair", "rocking_chair",
		"cutout_demon_medieval", "cutout_angel_modern", "med_tankard@0.3"]
const JOINS_IN := 0.5   # s: he presses that much after the button as the devil ducky and the wooden cutouts, which say what the real one just did, as whoever joins in would
const SMALL := {"chest": Vector3(-6, 0, 10), "train": Vector3(-2, 0, 10)}   # giants of the map's own, made small

var main
var _done := {}
var _heard := {}     # "real" / "disguise" -> [[name, dB, when], ...]
var _looked := {}    # number -> [looks, looks in which the two weren't the same, the first difference]
var _last := {}
var _was := ""
var _since := 0.0
var _late := false
var _train: Node3D
var _whistled := false


func _once(what: String, now: bool) -> bool:
	if not now or _done.has(what):
		return false
	_done[what] = true
	return true


func _now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


func _ben() -> Node3D:   # (how his disguise is drawn here)
	if main.role == "demon":
		return main.player._prop_visual()
	for r in main.net.remotes.values():
		if r.form != "":
			return r.get("_visual")
	return null


func _form() -> String:
	if main.role == "demon":
		return main.player.possessed_type
	for r in main.net.remotes.values():
		if r.form != "":
			return r.form
	return ""


func _real(i: int) -> Node3D:
	for c in main.props[i].get_children():
		if c is Node3D and not c is CollisionShape3D:
			return c
	return null


func _hear(a: Node, sound: String, db: float) -> void:
	for i in TYPES.size():
		if _real(i) != null and _real(i).is_ancestor_of(a):
			_heard["%d real" % i] = _heard.get("%d real" % i, []) + [[sound, db, _now()]]
			return
	if _ben() != null and _ben().is_ancestor_of(a):
		var i := TYPES.find(_form())
		_heard["%d disguise" % i] = _heard.get("%d disguise" % i, []) + [[sound, db, _now()]]


# Every part of it: where it is within the whole, how large, how it is turned, shown or not.
func _parts(v: Node3D) -> Array:
	var out := []
	for n: Node3D in v.find_children("*", "Node3D", true, false):
		if n.name == "PropAnim" or n.get_parent().name == "PropAnim" or n is AudioStreamPlayer3D:
			continue
		var x := v.global_transform.affine_inverse() * n.global_transform
		out.append([n.get_class(), n.visible, x, (n as MeshInstance3D).get_aabb() if n is MeshInstance3D else AABB()])
	return out


func _unlike(a: Node3D, b: Node3D) -> String:
	var p := _parts(a)
	var q := _parts(b)
	if p.size() != q.size():
		return "%d parts, %d" % [p.size(), q.size()]
	if p.is_empty():
		return "nothing there"
	if absf(a.global_basis.get_scale().y - b.global_basis.get_scale().y) > 0.001:
		return "%.3f and %.3f as large" % [a.global_basis.get_scale().y, b.global_basis.get_scale().y]
	for i in p.size():
		var x: Transform3D = p[i][2]
		var y: Transform3D = q[i][2]
		if p[i][0] != q[i][0] or p[i][1] != q[i][1] or not (p[i][3] as AABB).is_equal_approx(q[i][3]):
			return "part %d is another" % i
		if x.origin.distance_to(y.origin) > 0.002 or x.basis.x.distance_to(y.basis.x) > 0.01 or x.basis.y.distance_to(y.basis.y) > 0.01:
			return "part %d is elsewhere" % i
	return ""


# (How large it is along its own ways. Who becomes a bicycle faces along it, and the real one beside him stands across: as the world goes, the two
# had their length and their width the other way round. Jan 2)
func _tall(v: Node3D) -> Vector3:
	var box := AABB()
	var own := v.global_basis.orthonormalized().inverse()
	for m: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			var b := Transform3D(own) * m.global_transform * m.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	return box.size


func _at(at: Vector3) -> Node3D:
	for n: Node3D in main.world_root.find_children("*", "Node3D", true, false):
		if n.global_position.distance_to(at) < 0.02 and not n.find_children("*", "MeshInstance3D", true, false).is_empty():
			return n
	return null


func step(p) -> void:
	p.test_input = {}
	if main.state != main.State.HIDING or main.props.size() < TYPES.size():
		return
	Animator.ear = _hear
	_whistle()
	var t: float = HIDE - main.time_left
	if _once("small", t > 3.0):
		print("twin-size pickle %.3f %.3f %.3f" % [_tall(_real(TYPES.size())).x, _tall(_real(TYPES.size())).y, _tall(_real(TYPES.size())).z])
		for what: String in SMALL:
			var n := _at(SMALL[what])
			print("twin-size %s %s" % [what, "nothing" if n == null else "%.3f %.3f %.3f" % [_tall(n).x, _tall(n).y, _tall(n).z]])
	for i in TYPES.size():
		var last := i == TYPES.size() - 1
		var s := t - FROM - i * EACH - (POURS if last else 0.0)
		if s < 0.0:
			break
		if main.role == "demon":
			if s < 1.0 and _once("be %d" % i, true):
				if p.possessed_type != "":
					p.unpossess()
			if s > 0.4 and s < 2.0 and _once("become %d" % i, true):
				p.force_possess(TYPES[i])
				if last:
					print("twin: the last one")
			if _was == TYPES[i] and _now() - _since > 2.2 + (JOINS_IN if TYPES[i] == "pool_ducky_devil" else 0.0) and _once("press %d" % i, true):
				if not p.try_animate() and PropLib.PropAnims.can_animate(TYPES[i]):
					print("twin: E refused as %s" % TYPES[i])
		elif main.net.is_host and _was == TYPES[i] and _now() - _since > 2.2 and _once("button %d" % i, true):
			main.net.on_local_power(main.PowerLinks.all_triggers()[0].key())
	_watch()


# The little train's whistle: when it begins here, by this computer's own clock, which all these games share.
func _whistle() -> void:
	if _train == null:
		for n: Node in main.world_root.find_children("Train", "Node3D", true, false):
			if n.has_method("blow"):
				_train = n
		return
	var now: bool = _train.whistle.playing
	if now and not _whistled:
		print("twin-whistle %.3f from %.2f" % [Time.get_unix_time_from_system(), _train.whistle.get_playback_position()])
	_whistled = now


# (By when he changed on this very screen: on a busy PC one game's clock is a second or more behind another's.)
func _watch() -> void:
	var form := _form()
	if form != _was:
		_late = _was == "" and _looked.is_empty() and form == TYPES[-1]   # (he was that already when we came in)
		_say(TYPES.find(_was))
		_was = form
		_since = _now()
		_heard = {}
	var i := TYPES.find(form)
	if i < 0 or _ben() == null:
		return
	var s := _now() - _since
	var last := i == TYPES.size() - 1
	if s > (0.0 if _late else 0.7) and (s < 1.6 or _late or last and s > 9.5):   # (as they stand, before the press; the last one long after it too: E at 2.2 s, and it pours for 5.4)
		var l: Array = _looked.get_or_add(i, [0, 0, ""])
		var d := _unlike(_real(i), _ben())
		l[0] += 1
		if d != "":
			l[1] += 1
			if l[2] == "":
				l[2] = "%s, from %.1f s on" % [d, s]
		_last[i] = _tall(_ben())
		_last["real %d" % i] = _tall(_real(i))
		_last["turned %d" % i] = _ben().global_basis.orthonormalized()
	if last and s > 22.5:
		_say(i)


func _say(i: int) -> void:
	if i < 0 or not _once("say %d" % i, true):
		return
	var l: Array = _looked.get(i, [0, 0, ""])
	print("twin-look %s looks %d unlike %d real %s disguise %s why %s" % [TYPES[i], l[0], l[1], _cm(_last.get("real %d" % i)), _cm(_last.get(i)), l[2]])
	if _last.has("turned %d" % i):
		var faces: Vector3 = _last["turned %d" % i].z
		print("twin-faces %s %.3f %.3f %.3f" % [TYPES[i], faces.x, faces.y, faces.z])
	for who: String in ["real", "disguise"]:
		print("twin-heard %s %s %s" % [TYPES[i], who, _said(_heard.get("%d %s" % [i, who], []))])


func _cm(v: Variant) -> String:
	return "none" if v == null else "%.1fx%.1fx%.1f" % [v.x * 100.0, v.y * 100.0, v.z * 100.0]


# What it played, as "name:dB:tenths of a second since the first".
func _said(l: Array) -> String:
	if l.is_empty():
		return "nothing"
	return " ".join(l.map(func(e: Array) -> String: return "%s:%.1f:%d" % [e[0], e[1], roundi((e[2] - l[0][2]) * 10.0)]))
