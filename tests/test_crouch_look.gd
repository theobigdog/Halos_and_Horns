# How a crouching body is drawn (Dec 26: its feet hung 4 to 13 cm over the floor, more on the move; under a 1.3 m opening the
# head went into the wall, the face came out of its far side, and then the whole body was a third shorter from one picture
# to the next). For skins of both teams, with short and with tall crowns, in trousers and in gowns:
#   - crouched and standing still both soles are on the floor, sneaking the lower one is;
#   - on the way under an opening an angel can crouch through, facing any way, at any pace, nothing of the head or its crown
#     is ever in the wall, nobody is drawn squashed, and the head never jumps from one picture to the next; the wings stay
#     below it too, but for their tips;
#   - whoever stands at the wall, crouches there and goes on under it goes down for it in time too, and up again behind it, neither
#     squashed nor stuck halfway down where they stop;
#   - beside a crate, a table and a wall it crouches as in the open, and under a loose prop too (only a disguise would tell);
#   - standing again, everything is as it was.
#   godot --headless --fixed-fps 60 -s res://tests/test_crouch_look.gd [-- --only=TallKnightAmari,Krampus]
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const CLEAR := 1.3         # the openings for both teams
const THICK := 0.2
const WIDE := 1.1
const SKINS := ["TallKnightAmari", "MoonPriestess", "SunPriestess", "GlassSaint", "DiscoAngel", "SnowAngel", "AngelNovice", "Krampus", "Hellhound", "ElementalEarth", "TallSkeletonMinion"]
# [m/s, the way it faces against the way it goes (degrees)]: sneaking, sneaking on a belt, a dash's end
const PASSES := [[2.7, 0.0], [2.7, 90.0], [2.7, 180.0], [4.5, 0.0], [10.0, 0.0]]
const WALK_UP := 45.0      # how fast somebody gets going (m/s2; player.gd ground_accel)
# [m/s, the way it faces, does it stop right behind the wall]: on a belt, by itself
const AT_WALL := [[1.2, 0.0, true], [2.7, 0.0, false], [2.7, 90.0, true]]

var failures := 0
var only := []


# One body in the tree, and where its head, crown and soles are drawn (in the world), taken as the skeleton is posed.
class Drawn:
	var holder: AnimatableBody3D
	var rig: Node3D
	var sk: Skeleton3D
	var seen := Callable()
	var _head := -1
	var _hull := PackedVector3Array()
	var _crown := PackedVector3Array()
	var _feet := []
	var _wings := []       # [skeleton or mesh, bone (-1: none), point, the same in the mesh's other shape, the mesh]
	var _of := []          # (the meshes those were read from)

	func _init(role: String, outfit: Dictionary, tree: SceneTree) -> void:
		holder = AnimatableBody3D.new()
		holder.sync_to_physics = false
		var cs := CollisionShape3D.new()
		cs.shape = SphereShape3D.new()
		holder.add_child(cs)
		tree.root.add_child(holder)
		rig = Characters.build(role, outfit, 1.7)
		rig.scale = Vector3.ONE * preload("res://scripts/bodies.gd").scale_for(role)
		holder.add_child(rig)
		sk = rig._sk
		_head = sk.find_bone("head")
		_hull = Characters.tall_script(outfit["head"]).hull()
		for a in sk.get_children():
			if a is BoneAttachment3D and a.bone_name == "head":
				for m: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
					var xf := m.transform
					var p := m.get_parent()
					while p != a:
						if p is Node3D:
							xf = p.transform * xf
						p = p.get_parent()
					for k in 8:
						_crown.append(xf * m.get_aabb().get_endpoint(k))
		# (the sole at rest: under the heel, under the ball of the foot, under the toes' tip)
		for s in ["l", "r"]:
			var f := sk.find_bone("foot." + s)
			var t := sk.find_bone("toes." + s)
			var ankle := sk.get_bone_global_rest(f)
			var ball := sk.get_bone_global_rest(t)
			var l := ball.origin.z - ankle.origin.z
			_feet.append([[f, ankle.affine_inverse() * Vector3(ball.origin.x, 0, ankle.origin.z - 0.35 * l)], [f, ankle.affine_inverse() * Vector3(ball.origin.x, 0, ball.origin.z)],
					[t, ball.affine_inverse() * Vector3(ball.origin.x, 0, ball.origin.z + 0.6 * l)]])
		sk.skeleton_updated.connect(func() -> void:
			if seen.is_valid():
				seen.call())

	func _feathers(m: MeshInstance3D) -> void:
		var bones := m.get_node_or_null(m.skeleton) as Skeleton3D if m.skin != null else null
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			# (a demon's are shut when it crouches, the Moon Priestess's inner feathers draw up: a shape on the mesh)
			var shut: PackedVector3Array = m.mesh.surface_get_blend_shape_arrays(i)[0][Mesh.ARRAY_VERTEX] if m.mesh.get_blend_shape_count() > 0 else PackedVector3Array()
			var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / vs.size() if bones != null else 0
			for v in range(0, vs.size(), maxi(vs.size() / 60, 1)):
				var p := vs[v]
				var q := p
				if not shut.is_empty():
					q = shut[v] if (m.mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED else p + shut[v]
				if per == 0:
					_wings.append([m, -1, p, q, m])
					continue
				var most := v * per
				for k in per:
					if a[Mesh.ARRAY_WEIGHTS][v * per + k] > a[Mesh.ARRAY_WEIGHTS][most]:
						most = v * per + k
				var bind: int = a[Mesh.ARRAY_BONES][most]
				var b := m.skin.get_bind_bone(bind)
				_wings.append([bones, b if b >= 0 else bones.find_bone(m.skin.get_bind_name(bind)), m.skin.get_bind_pose(bind) * p, m.skin.get_bind_pose(bind) * q, m])

	func feathers() -> PackedVector3Array:
		if rig.wings != null and (_wings.is_empty() or _of.any(func(o: Array) -> bool: return o[0].mesh != o[1])):
			# (not before it has been driven: wing_motion.gd gives them their joints then; and again once a mesh gets its shape)
			_wings.clear()
			_of.clear()
			for m: MeshInstance3D in rig.wings.find_children("*", "MeshInstance3D", true, false):
				_feathers(m)
				_of.append([m, m.mesh])
		var out := PackedVector3Array()
		for w: Array in _wings:
			var m: MeshInstance3D = w[4]
			var p: Vector3 = (w[2] as Vector3).lerp(w[3], m.get_blend_shape_value(0)) if m.mesh.get_blend_shape_count() > 0 else w[2]
			out.append((w[0] as Node3D).global_transform * ((w[0] as Skeleton3D).get_bone_global_pose(w[1]) * p if w[1] >= 0 else p))
		return out

	# How far the wings reach in front of where they are fixed to the back, across the bent chest (m).
	func through() -> float:
		var chest := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("chest"))
		var ahead := chest.basis.z.normalized()
		var out := -INF
		for q in feathers():
			out = maxf(out, ahead.dot(q))
		var root: float = rig._wm._wings.map(func(w: Dictionary) -> float: return ahead.dot((w["node"] as Node3D).global_position)).max()
		return out - root

	func at(crown: bool) -> PackedVector3Array:
		return sk.global_transform * (sk.get_bone_global_pose(_head) * (_crown if crown else _hull))

	func soles() -> Array:
		return _feet.map(func(f: Array) -> float:
			var y := INF
			for p in f:
				y = minf(y, (sk.global_transform * sk.get_bone_global_pose(p[0]) * (p[1] as Vector3)).y)
			return y)

	func top(crown := false) -> float:
		var y := -INF
		for p in at(crown):
			y = maxf(y, p.y)
		return y


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func box(c: Vector3, s: Vector3, group := "") -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = s
	b.add_child(cs)
	if group != "":
		b.add_to_group(group)
	root.add_child(b)
	b.global_position = c
	return b


# A thin wall behind the back, and a low beam on its far side.
func _nook(c: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	box(c + Vector3(0, 1.5, 0.3), Vector3(3, 3, 0.04)).reparent(n)
	box(c + Vector3(0, 1.45, 0.75), Vector3(3, 0.3, 0.6)).reparent(n)
	return n


func _run() -> void:
	box(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	# the wall with the opening, at x = 0
	box(Vector3(0, CLEAR + 1.0, 0), Vector3(3.0, 2.0, THICK))
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * (WIDE + 1.0) * 0.5, CLEAR * 0.5, 0), Vector3(1.0, CLEAR, THICK))
	for role: String in ["angel", "demon"]:
		for e: Array in Characters.matching_sets(role):
			var who: String = e[1]["head"]
			if who in (SKINS if only.is_empty() else only):
				await _one(who, role, e[1])
	preload("res://scripts/bg_tasks.gd").finish_all()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


func _one(who: String, role: String, outfit: Dictionary) -> void:
	var d := Drawn.new(role, outfit, self)
	# standing, crouched, sneaking, in the open
	var open := Vector3(20, 0, 20)
	d.holder.global_position = open
	await frames(30)
	var tall := [0.0]
	d.seen = func() -> void: tall[0] = d.top()
	await frames(2)
	var stood: float = tall[0]
	d.rig.crouching = true
	await frames(30)
	var s := {"still": 0.0, "low": INF, "high": -INF, "top": 0.0}
	d.seen = func() -> void:
		for y: float in d.soles():
			s["still"] = y if absf(y) > absf(s["still"]) else s["still"]
		s["top"] = maxf(s["top"], d.top())
	await frames(60)
	var crouched: float = s["top"]
	d.seen = Callable()
	for i in 90:
		d.holder.global_position.z -= 2.7 / 60.0
		await physics_frame
		if i == 30:
			d.seen = func() -> void:
				var y: float = d.soles().min()
				s["low"] = minf(s["low"], y)
				s["high"] = maxf(s["high"], y)
	check(absf(s["still"]) < 0.012, "%s crouched, standing still: both soles on the floor (%.1f cm off at most)" % [who, s["still"] * 100.0])
	check(s["low"] > -0.02 and s["high"] < 0.02, "...sneaking, the lower one is (%.1f to %.1f cm)" % [s["low"] * 100.0, s["high"] * 100.0])
	# under the opening
	for p: Array in PASSES:
		var w := {"head": 0.0, "crown": 0.0, "jump": 0.0, "was": 0.0, "least": 1.0, "low": INF, "wings": 0.0, "z": 0.0, "through": -INF}
		d.seen = Callable()
		d.rig.rotation.y = deg_to_rad(p[1])
		var far := maxf(1.8, float(p[0]) * 0.8)
		d.holder.global_position = Vector3(0, 0, far + 1.0)
		await frames(20)
		d.seen = func() -> void:
			for part in ["head", "crown"]:
				for q in d.at(part == "crown"):
					if absf(q.x) < WIDE * 0.5:
						w[part] = maxf(w[part], minf(q.y - CLEAR, THICK * 0.5 - absf(q.z)))
			for q in d.feathers():
				if absf(q.x) < WIDE * 0.5 and absf(q.z) < THICK * 0.5 and q.y - CLEAR > w["wings"]:
					w["wings"] = q.y - CLEAR
					w["z"] = d.holder.global_position.z
			if absf(d.holder.global_position.z) < 0.3 and d.rig.wings != null:
				w["through"] = maxf(w["through"], d.through())
			var y := d.top()
			if w["was"] > 0.0:
				w["jump"] = maxf(w["jump"], absf(y - w["was"]))
			w["was"] = y
			w["low"] = minf(w["low"], y)
			w["least"] = minf(w["least"], d.rig.low)
		while d.holder.global_position.z > -far:
			d.holder.global_position.z -= float(p[0]) / 60.0
			await physics_frame
		var how := "%s under a %.1f m opening at %.1f m/s, facing %d degrees off" % [who, CLEAR, p[0], p[1]]
		check(w["head"] < 0.003 and w["crown"] < 0.003, "%s: head and crown never in the wall (%.1f, %.1f cm)" % [how, w["head"] * 100.0, w["crown"] * 100.0])
		if d.rig.wings != null:
			check(w["wings"] < (0.06 if p[0] < 5.0 else 0.12), "...its wings below it (%.1f cm in it, %.1f m on)" % [w["wings"] * 100.0, -w["z"]])
			if role == "angel":
				# (Ted, Dec 26: "Amari looks like he is carrying his wings at his sides, and that they are not actually attached")
				check(w["through"] < (0.12 if p[0] < 5.0 else 0.25), "...and on its back, no feather through the chest (%.1f cm in front of the shoulder blades)" % [w["through"] * 100.0])
		# (as fast as that opening asks for: down in the time it takes to get there)
		var may := 0.05 if p[0] < 5.0 else 0.1
		check(w["jump"] < may and w["least"] > 0.999, "...it goes down for it and up again without a jump (%.1f cm in one picture at most; lowest %.2f m), and is not drawn squashed (x%.2f)" % [w["jump"] * 100.0, w["low"], w["least"]])
	await _at_the_wall(who, role, d, stood)
	# beside things it can't go under, and under a loose prop, it crouches as in the open
	d.rig.rotation.y = 0.0
	d.seen = Callable()
	for t: Array in [["a crate", box(open + Vector3(0, 0.6, -0.95), Vector3(1.2, 1.2, 1.2))], ["a table", box(open + Vector3(0, 0.55, -0.8), Vector3(1.6, 0.08, 0.8))],
			["a wall", box(open + Vector3(0, 1.5, -0.46), Vector3(3, 3, 0.2))], ["a wall with something low behind it", _nook(open)], ["(under) a loose prop", box(open + Vector3(0, 1.5, 0), Vector3(1, 0.3, 1), "prop")]]:
		d.holder.global_position = open
		await frames(40)
		s["top"] = 0.0
		s["least"] = INF
		d.seen = func() -> void: s["least"] = minf(s["least"], d.top())
		await frames(50)
		d.seen = Callable()
		check(s["least"] > crouched - 0.06 and d.rig.low == 1.0, "%s crouched beside %s: as in the open (%.2f m, there %.2f)" % [who, t[0], s["least"], crouched])
		(t[1] as Node).free()
	# up again
	d.rig.crouching = false
	await frames(40)
	d.seen = func() -> void: tall[0] = d.top()
	await frames(2)
	check(absf(tall[0] - stood) < 0.02 and d.rig.low == 1.0, "...and stands up as tall as before (%.2f m)" % tall[0])
	d.seen = Callable()
	d.holder.queue_free()
	await frames(1)


# Up to the wall standing, down there and on under the opening, and up again as soon as there is room behind it: going on, or stopping.
func _at_the_wall(who: String, role: String, d: Drawn, stood: float) -> void:
	var beside: float = THICK * 0.5 + (Bodies.solid(role)[0] as CapsuleShape3D).radius + 0.01
	for t: Array in AT_WALL:
		var w := {"in": 0.0, "jump": 0.0, "was": 0.0, "least": 1.0, "n": 0}
		d.seen = Callable()
		d.rig.rotation.y = deg_to_rad(t[1])
		d.holder.global_position = Vector3(0, 0, beside)
		await frames(30)
		d.seen = func() -> void:
			var deep := 0.0
			for q in d.at(false) + d.at(true):
				if absf(q.x) < WIDE * 0.5:
					deep = maxf(deep, minf(q.y - CLEAR, THICK * 0.5 - absf(q.z)))
			w["in"] = maxf(w["in"], deep)
			# (stopping right beside the wall, a wide halo is in it as it is at any wall)
			w["n"] += 1 if deep > 0.01 and (d.rig.crouching or not t[2]) else 0
			var y := d.top()
			if w["was"] > 0.0:
				w["jump"] = maxf(w["jump"], absf(y - w["was"]))
			w["was"] = y
			w["least"] = minf(w["least"], d.rig.low)
		await frames(1)
		d.rig.crouching = true
		var v := 0.0
		while d.holder.global_position.z > -beside:
			await physics_frame
			v = move_toward(v, t[0], WALK_UP / 60.0)
			d.holder.global_position.z -= v / 60.0
		d.rig.crouching = false
		for i in 40:
			await physics_frame
			if not t[2]:
				d.holder.global_position.z -= v / 60.0
		await frames(30)   # (a walk has the head up to 13 cm lower)
		var free: bool = d.rig._room == INF and d.rig._crouch.amount == 0.0
		var how := "%s standing at the wall, crouched there and on at %.1f m/s, facing %d degrees off" % [who, t[0], t[1]]
		# (the face is at the wall already when it starts to go down: it can't be under it in time, but it is at once: in 3 or 4 pictures, the
		# tallest crowns in 8)
		check(w["n"] <= 8, "%s: head and crown in the wall for no more than a blink (%d pictures, %.1f cm)" % [how, w["n"], w["in"] * 100.0])
		check(w["jump"] < 0.17 and w["least"] > 0.999, "...down and up again without a jump (%.1f cm in one picture at most), and not drawn squashed (x%.2f)" % [w["jump"] * 100.0, w["least"]])
		check(free and absf(w["was"] - stood) < 0.05, "...and stands as tall as anywhere %s (%.2f m, in the open %.2f)" % ["where it stops behind it" if t[2] else "behind it", w["was"], stood])
	d.seen = Callable()
