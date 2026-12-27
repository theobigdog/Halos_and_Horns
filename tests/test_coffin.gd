# The decorated coffin's skeleton gets up and dances (Dec 26: coffin_dance.gd): lying there he is what he always was; up, his
# bones hold together, stay out of the boards and the floor, nothing leaps, and he ends as he began, however often and whenever E is
# pressed; and what one bumps into never changes.   -- --port=7843
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Dance = preload("res://scripts/coffin_dance.gd")
const GP = preload("res://scripts/graveyard_props.gd")
const MapData = preload("res://scripts/map_data.gd")
const PowerLinks = preload("res://scripts/power_links.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const ID := "halloween/coffin_decorated"

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += int(not ok)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_as_it_was()
	_up_and_down()
	_pressed_again()
	for s: String in Dance.ALL:
		var w: AudioStreamWAV = Sounds.get_sound(s)
		check(w.get_length() > 0.2, "sound %s: %.2f s" % [s, w.get_length()])
	for s: Array in Dance.sounds(Dance.KIND):
		check(s[1] in Dance.ALL and float(s[0]) < float(Dance.TIME[Dance.KIND]), "%s has its place at %.2f s" % [s[1], s[0]])
	await _in_a_round()
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(mini(fails, 1))


# What is shown of it: {mesh's name: [triangles, box]}
func _shown(v: Node3D) -> Dictionary:
	var out := {}
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree():
			out[String(mi.name)] = [mi.mesh.get_faces().size() / 3, mi.transform * mi.get_aabb()]
	return out


func _as_it_was() -> void:
	var v: Node3D = PropLib.make_visual(ID)
	root.add_child(v)
	var s := _shown(v)
	print(s)
	var all := 0
	for m: String in s:
		all += s[m][0]
	check(s.has("SkelBone") and s["SkelBone"][0] == BONE and s["SkelTooth"][0] == TOOTH, "lying there he has the bones he always had (%d + %d triangles)" % [s["SkelBone"][0], s["SkelTooth"][0]])
	check(all < 14000, "the whole prop: %d triangles" % all)
	check(v.find_child("Dancer", true, false) == null, "nothing extra in it until somebody presses E")
	PropAnims.press(v, ID, 1)
	var an: Node3D = v.get_node("PropAnim")
	(an._tw["tool"] as Tween).kill()
	an._tool_act_at(1.3)
	var up := _shown(v)
	var bones := 0
	for m: String in up:
		if not s.has(m):
			bones += up[m][0]
	check(not up.has("SkelBone") and not up.has("SkelTooth") and bones == BONE + TOOTH, "up, he is the same bones and no more (%d)" % bones)
	an._tool_act_at(Dance.TIME[Dance.KIND])
	check(_shown(v) == s, "and at the end it is what it was")
	v.free()


const BONE := 4250   # (v0.20.2)
const TOOTH := 112


func _up_and_down() -> void:
	var v: Node3D = PropLib.make_visual(ID)
	root.add_child(v)
	PropAnims.press(v, ID, 1)
	var an: Node3D = v.get_node("PropAnim")
	(an._tw["tool"] as Tween).kill()
	var acts: Dictionary = an._p["acts"]
	var T: float = Dance.TIME[Dance.KIND]
	# lying: every bone exactly where it is drawn
	var off := 0.0
	for x: Transform3D in Dance.bones(Dance._rest).values():
		off = maxf(off, maxf(x.origin.length(), maxf((x.basis.x - Vector3.RIGHT).length(), (x.basis.y - Vector3.UP).length())))
	check(off < 0.0005, "his bones as they lie are the still skeleton's (%.6f)" % off)
	var pts := {}
	for part: String in Dance._meshes:
		pts[part] = (Dance._meshes[part] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# (lying, the tips of his toes are in the foot board, as they always were: never out of it)
	var walls := [PackedVector2Array(GP._grow(GP._coffin_outline(), -0.05)), PackedVector2Array(GP._grow(GP._coffin_outline(), -0.005))]
	var low := 9.0
	var low_at := []
	var through := {}
	var apart := 0.0
	var leap := 0.0
	var leap_at := []
	var top := 0.0
	var wide := 0.0
	var last := {}
	var steps := int(T * 60.0)
	for f in steps + 1:
		var t := minf(f / 60.0, T - 0.0001)
		an._tool_act_at(maxf(t, 0.0001))
		for part: String in pts:
			var x: Transform3D = (acts[part] as Node3D).transform
			var n: PackedVector3Array = x * (pts[part] as PackedVector3Array)
			for p in n:
				if p.y < low:
					low = p.y
					low_at = [part, snappedf(t, 0.01)]
				top = maxf(top, p.y)
				wide = maxf(wide, absf(p.x))
				if p.y < 0.5 and not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), walls[0 if t > 0.6 and t < Dance.DROP + 0.4 else 1]):
					through["%s %.1f" % [part, t]] = through.get("%s %.1f" % [part, t], 0) + 1
			var mid: Vector3 = x * (Dance._meshes[part] as Mesh).get_aabb().get_center()
			if last.has(part) and mid.distance_to(last[part]) > leap:
				leap = mid.distance_to(last[part])
				leap_at = [part, snappedf(t, 0.01)]
			last[part] = mid
		for i in 2:   # (a joint: the same point on both its bones)
			for j: Array in [["hips", "thigh", GP.HIP], ["thigh", "shin", GP.KNEE], ["shin", "foot", GP.ANKLE], ["chest", "arm", GP.SHOULDER], ["arm", "fore", GP.ELBOW], ["fore", "hand", GP.WRIST]]:
				var at: Vector3 = GP.sleeper["lies"] * (j[2][i] as Vector3)
				var a: String = j[0] if acts.has(j[0]) else "%s%d" % [j[0], i]
				apart = maxf(apart, ((acts[a] as Node3D).transform * at).distance_to((acts["%s%d" % [j[1], i]] as Node3D).transform * at))
	check(apart < 0.002, "his joints hold (%.4f m apart at most)" % apart)
	check(low > 0.098, "nothing of him goes through the bottom (%.3f m, %s)" % [low, low_at])
	check(through.is_empty(), "...nor through the sides %s" % [through])
	check(leap < 0.2, "nothing leaps: %.3f m in a sixtieth at most, %s" % [leap, leap_at])
	check(top > 1.9 and top < 2.45, "on his feet he is %.2f m tall, %.2f m to a side" % [top, wide])
	v.free()


# E again at every moment of it: he goes on from where he is.
func _pressed_again() -> void:
	var T: float = Dance.TIME[Dance.KIND]
	var leap := 0.0
	var worst := 0.0
	var low := 9.0
	for k in 38:
		var v: Node3D = PropLib.make_visual(ID)
		root.add_child(v)
		PropAnims.press(v, ID, 1)
		var an: Node3D = v.get_node("PropAnim")
		(an._tw["tool"] as Tween).kill()
		var when := (k + 0.5) / 38.0 * T
		an._tool_act_at(when)
		var acts: Dictionary = an._p["acts"]
		var was := {}
		for part: String in Dance._meshes:
			was[part] = (acts[part] as Node3D).transform * (Dance._meshes[part] as Mesh).get_aabb().get_center()
		PropAnims.press(v, ID, 2)
		(an._tw["tool"] as Tween).kill()
		var from: float = Dance.again(when)
		var t := from
		while t < minf(from + 0.6, T):
			an._tool_act_at(t + 0.0001)
			for part: String in was:
				var now: Vector3 = (acts[part] as Node3D).transform * (Dance._meshes[part] as Mesh).get_aabb().get_center()
				if now.distance_to(was[part]) > leap:
					leap = now.distance_to(was[part])
					worst = when
				was[part] = now
				low = minf(low, now.y)
			t += 1.0 / 60.0
		an._tool_act_at(T)
		if not (acts["Body"] as Node3D).visible or (acts["Dancer"] as Node3D).visible:
			check(false, "pressed at %.2f s he ends lying there" % when)
		v.free()
	check(leap < 0.25 and low > 0.1, "E again, at any moment: no leaps (%.3f m in a sixtieth, pressed at %.2f s), nothing through the floor (%.2f)" % [leap, worst, low])


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _solid(b: Node) -> Array:
	var out := []
	for c in b.find_children("*", "CollisionShape3D", true, false):
		out.append([c.shape.get_class(), c.shape.size.snappedf(0.001) if c.shape is BoxShape3D else Vector3.ZERO, c.position.snappedf(0.001), c.disabled])
	return out


func _in_a_round() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(5)
	main.load_map(MapData.clean({"pieces": [
		{"type": "prop", "prop": ID, "pos": [2, 0, 4]}, {"type": "prop", "prop": ID, "pos": [8, 0, 4], "power": 1},
		{"type": "building", "kind": "power_button_modern", "pos": [8, 1.0, 9], "power": 1}], "time": "day"}))
	main.role = "demon"
	main.start_practice()
	await frames(20)
	var real: Node3D = null
	for p in main.props:
		if is_instance_valid(p) and absf(p.global_position.x - 8.0) < 0.5:
			real = p
	check(real != null, "a coffin on a button")
	var before := _solid(real)
	var player: Node3D = main.player
	player.become_possessed(ID, Vector3(14, 0.05, 4), 0.0, -1)
	await frames(30)
	var at: Vector3 = player.global_position
	var shape := _solid(player)
	# a button on the one, E in the other, in the same moment: the same bones in the same places all the way through
	PowerLinks.host_fire(PowerLinks.all_triggers()[0])
	player._anim_cd = 0.0
	check(player.try_animate(), "E, worn")
	await frames(3)
	var a: Node3D = real.find_child("PropAnim", true, false)
	var b: Node3D = (player._prop_visual() as Node3D).get_node("PropAnim")
	check(a != null and a._p.has("acts"), "the real one dances to its button")
	var moved := 0.0
	var differ := 0.0
	for i in 40:
		await frames(6)
		moved = maxf(moved, player.global_position.distance_to(at))
		var t := 0.09 * i + 0.05
		a._tool_act_at(t)
		b._tool_act_at(t)
		for part: String in Dance._meshes:
			differ = maxf(differ, (a._p["acts"][part] as Node3D).position.distance_to((b._p["acts"][part] as Node3D).position))
	check(differ < 0.00001, "real or a demon in it: bone for bone the same dance (%.6f)" % differ)
	check(moved < 0.02 and _solid(player) == shape and _solid(real) == before, "neither moved (%.4f m) nor changed what one bumps into" % moved)
	player.queue_free()
	main.queue_free()
	await frames(3)
