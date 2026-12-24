# The chairs for the deck and the poolside and the pool toys (pool_props.gd), Dec 24: budgets, sizes as declared, big enough to
# hide as, in the palette and in one row with their other colors, E actions that end exactly as they began, chairs that stay
# folded or flat, a cloth that keeps its length all the way down, and sounds that are there and not too loud. Headless:
#   godot --headless -s res://tests/test_pool.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Pool = preload("res://scripts/pool_props.gd")
const Chairs = preload("res://scripts/pool_chairs.gd")
const PoolSounds = preload("res://scripts/pool_sounds.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Menus = preload("res://scripts/creative_menus.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Targets = preload("res://tools/prop_targets.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_all()
	_once()
	_bends()
	for id: String in Pool.SPECS:
		if Pool.TOGGLES.has(Pool.act(id)):
			_toggles(id)
	_linkage()
	_sounds()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func triangles(n: Node) -> int:
	var t := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		t += mi.mesh.get_faces().size() / 3
	return t


func _acts(v: Node3D) -> Dictionary:
	var acts := {}
	for c: Node3D in v.find_children("Act_*", "Node3D", true, false):
		c.set_meta("rest", c.transform)
		c.set_meta("shown", c.visible)
		acts[String(c.name).trim_prefix("Act_")] = c
	return acts


func _to(n: Node3D, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var c: Node = n
	while c != top:
		xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf


# Everything of it as it stands: places and meshes, one line each.
func _shown(n: Node3D) -> String:
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		out.append("%d %s %s" % [mi.mesh.get_instance_id(), mi.is_visible_in_tree() or not n.is_inside_tree(), _to(mi, n)])
	return "\n".join(out)


# The corners of a mesh, bent as its node says.
func _corners(mi: MeshInstance3D) -> PackedVector3Array:
	var am := mi.mesh as ArrayMesh
	if am.get_blend_shape_count() == 0:
		return am.get_faces()
	var v: PackedVector3Array = am.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var to := am.surface_get_blend_shape_arrays(0)
	var out := v.duplicate()
	for i in to.size():
		var w := mi.get_blend_shape_value(i)
		if w != 0.0:
			var s: PackedVector3Array = to[i][Mesh.ARRAY_VERTEX]
			for q in out.size():
				out[q] += (s[q] - v[q]) * w
	return out


func _all() -> void:
	check(Pool.SPECS.size() == 28 and Pool.types().keys().all(func(id): return PropLib.TYPES.has(id)), "28 pool props, all of them in the game")
	var groups := {}
	for id: String in Pool.SPECS:
		var wrong := []
		var v: Node3D = PropLib.make_visual(id)
		var tris := triangles(v)
		if tris >= 14000:
			wrong.append("%d triangles" % tris)
		var was: Vector3 = Pool.SPECS[id][1]
		var is_ := Pool.built_size(id)
		if (is_ - was).length() >= 0.012:
			wrong.append("built %s, declared %s" % [is_.snappedf(0.001), was])
		var low := 0.0
		var lying := 0   # (faces pressed onto the ground would flicker with the floor: only a sole may lie there, facing down)
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			var xf := _to(mi, v)
			var f := mi.mesh.get_faces()
			for i in range(0, f.size(), 3):
				var a := xf * f[i]
				var b := xf * f[i + 1]
				var c := xf * f[i + 2]
				low = minf(low, minf(a.y, minf(b.y, c.y)))
				if maxf(a.y, maxf(b.y, c.y)) < 0.0008 and (b - a).cross(c - a).y < -1e-9:
					lying += 1
		if low < -0.0015 or lying > 0:
			wrong.append("under the floor %.4f, %d faces up on it" % [low, lying])
		var shows := Targets.shows(PropLib.TYPES[id])
		if shows < 0.15 or PropLib.is_small(id):
			wrong.append("%.3f m2 to hit" % shows)
		if not PropLib.in_palette(id) or not (Pool.SPECS[id][3] as Array).all(func(c): return c in Cats.cats(id)):
			wrong.append("palette %s" % [Cats.cats(id)])
		if Menus.family("prop:" + id) != Pool.family(id):
			wrong.append("family %s" % Menus.family("prop:" + id))
		if PropAnims.kind(id) != Pool.act(id) or PropAnims.verb(id) == "":
			wrong.append("no E")
		groups[Pool.family(id)] = groups.get(Pool.family(id), 0) + 1
		v.free()
		check(wrong.is_empty(), "%s: %d triangles, %s, shows %.2f m2 %s" % [id, tris, is_.snappedf(0.01), shows, wrong])
	check(groups.size() == 10 and Menus.family("prop:sport_beachball") == "Beach ball", "ten kinds of them, each in one row with its colors; the beach ball there was joins the new ones %s" % [groups])
	var ball: Dictionary = PropLib.TYPES["pool_ball_ocean"]
	check(ball.get("round", false) and ball.has("bouncy") and ball["shape"] == "cylinder", "the beach balls roll and bounce as the old one does")


func _once() -> void:
	var seen := {}
	for id: String in Pool.SPECS:
		var kind := Pool.act(id)
		if Pool.TOGGLES.has(kind) or seen.has(id.get_slice("_", 1)):
			continue
		seen[id.get_slice("_", 1)] = true
		var v: Node3D = Pool.make(id)
		var acts := _acts(v)
		var at_rest := _shown(v)
		var T: float = Pool.TIME[kind]
		var moved := 0.0
		var sunk := 0.0
		var jump := 0.0
		var last := {}
		for i in 121:
			Pool.pose(id, acts, T * i / 120.0)
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				var xf := _to(mi, v)
				var f: PackedVector3Array = _corners(mi) if mi.has_meta("stages") else mi.mesh.get_faces()
				var now := PackedVector3Array()
				for q in range(0, f.size(), maxi(f.size() / 60, 1)):
					now.append(xf * f[q])
				if last.has(mi) and not mi.has_meta("stages"):   # (a bent mesh lists its corners another way)
					for q in now.size():
						jump = maxf(jump, now[q].distance_to(last[mi][q]))
				elif last.has(mi) and mi.has_meta("stages") and now.size() == last[mi].size() and i > 2 and i < 119:
					for q in now.size():
						jump = maxf(jump, now[q].distance_to(last[mi][q]))
				if i == 0:
					mi.set_meta("first", now)
				elif not mi.has_meta("stages"):
					for q in now.size():
						moved = maxf(moved, now[q].distance_to(mi.get_meta("first")[q]))
				elif mi.mesh == mi.get_meta("stages")[2]:
					moved = maxf(moved, absf(mi.get_blend_shape_value(0)) * 0.05)
				last[mi] = now
				if i % 4 == 0:
					for q in range(0, f.size(), 7):
						sunk = minf(sunk, (xf * f[q]).y)
		check(_shown(v) == at_rest and moved > 0.02 and not Pool.sounds(kind).is_empty(), "%s: E (%s) moves it %.2f m, and it ends exactly as it was" % [id, Pool.VERBS[kind], moved])
		check(sunk > -0.012 and jump < 0.14, "...never into the floor (%.3f) and never in a jerk (%.2f m)" % [sunk, jump])
		v.free()


# What bends: both ways as far as it goes, and nothing of it turned inside out or stretched to rags.
func _bends() -> void:
	for e: Array in [["pool_lawn_green", "Web", [[1.0], [-0.8]]], ["pool_noodles", "Noodles", [[1.0, 0.0], [0.0, 1.0], [-0.7, 0.7], [-1.0, 0.0], [0.0, -1.0]]]]:
		var v: Node3D = Pool.make(e[0])
		var mi: MeshInstance3D = v.find_child("Act_" + String(e[1]), true, false)
		var st: Array = mi.get_meta("stages")
		check((st[0] as ArrayMesh).get_blend_shape_count() == 0 and (st[2] as ArrayMesh).get_blend_shape_count() > 0, "%s: a plain mesh at rest (the map cache keeps no others)" % e[0])
		var a: Array = (st[2] as ArrayMesh).surface_get_arrays(0)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var rest: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		mi.mesh = st[2]
		var most := 1.0
		var low := 9.0
		for w: Array in e[2]:
			for i in w.size():
				mi.set_blend_shape_value(i, w[i])
			var p := _corners(mi)
			for i in range(0, ix.size(), 3):
				var was := rest[ix[i]].distance_to(rest[ix[i + 1]])
				if was > 0.004:
					most = maxf(most, p[ix[i]].distance_to(p[ix[i + 1]]) / was)
			for q in p:
				low = minf(low, q.y)
		check(most < 1.9 and low > 0.0, "...bent, no edge of it grows more than %.2f times as long, and it stays over the floor (%.3f)" % [most, low])
		v.free()


func _toggles(id: String) -> void:
	var wrong := []
	var kind := Pool.act(id)
	var a: Node3D = PropLib.make_visual(id)
	var b: Node3D = PropLib.make_visual(id)
	root.add_child(a)
	root.add_child(b)
	var open := _shown(a)
	if open.count("\n") != _shown(b).count("\n"):
		wrong.append("two of them differ")
	PropAnims.press(a, id, 1)
	var an: Node3D = a.get_node("PropAnim")
	an._toggle_at(0.5, 1.0, 0.0)
	if _shown(a) == open or an._p["open"] <= 0.0 or an._p["open"] >= 1.0:
		wrong.append("half way it is %s" % an._p["open"])
	an._toggle_at(1.0, 1.0, 0.0)
	var shut := _shown(a)
	PropAnims.press(a, id, 2)
	an._toggle_at(0.4, 0.0, 1.0)
	var part: float = an._p["open"]
	PropAnims.press(a, id, 3)   # (again, on its way up: back down from there)
	an._toggle_at(0.0, part, 0.0)
	if absf(an._p["open"] - part) > 0.001:
		wrong.append("it jumps from %.2f to %.2f" % [part, an._p["open"]])
	an._toggle_at(1.0, part, 0.0)
	if _shown(a) != shut:
		wrong.append("shut twice, it differs")
	PropAnims.press(a, id, 4)
	an._toggle_at(1.0, 0.0, 1.0)
	if _shown(a) != open:
		wrong.append("open again, it differs")
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(id, 1))
	root.add_child(placed)
	if _shown(placed) != shut or shut == open:
		wrong.append("one placed shut isn't as one pressed shut")
	var box := AABB()
	var low := 9.0
	for mi: MeshInstance3D in placed.find_children("*", "MeshInstance3D", true, false):
		var b2 := _to(mi, placed) * mi.mesh.get_aabb()
		box = b2 if box.size == Vector3.ZERO else box.merge(b2)
	low = box.position.y
	var says: Vector3 = Pool.SPECS[id][5]["shut"]
	if (box.size - says).length() > 0.03 or absf(box.get_center().x) > 0.01 or absf(box.get_center().z) > 0.02 or low < -0.002:
		wrong.append("shut it is %s round %s, declared %s" % [box.size.snappedf(0.001), box.get_center().snappedf(0.001), says])
	if not PropAnims.has_state(id) or PropAnims.state_name(id, 0) == PropAnims.state_name(id, 1):
		wrong.append("no names for its states")
	for way: bool in [true, false]:
		if Pool.toggle_sounds(kind, way).is_empty() or Pool.toggle_sounds(kind, way).any(func(s): return float(s[0]) >= 1.0):
			wrong.append("no sound")
		var last := 0.0
		for i in range(1, 51):
			var now := Pool.ease_of(kind, way, i / 50.0)
			if now < last - 1e-6 or now - last > 0.12:
				wrong.append("jerky at %.2f" % (i / 50.0))
			last = now
		if Pool.ease_of(kind, way, 0.0) != 0.0 or not is_equal_approx(last, 1.0):
			wrong.append("doesn't get there")
	for v: Node3D in [a, b, placed]:
		v.free()
	check(wrong.is_empty(), "%s: stays %s or %s as it was left, and one placed that way is the same %s" % [id, Pool.TOGGLES[kind][0], Pool.TOGGLES[kind][1], wrong])


# The canvas chair and the lounger all the way through: feet on the ground, everything as long as it is, the cloth too.
func _linkage() -> void:
	var worst := 0.0
	var stretch := 0.0
	var low := 9.0
	var middle := 0.0
	for i in 41:
		var u := i / 40.0
		var j := Chairs._joints(u)
		worst = maxf(worst, absf((j["F"] as Vector2).distance_to(j["P"]) - Chairs.F_P))
		worst = maxf(worst, absf((j["J"] as Vector2).distance_to(j["N"]) - Chairs.J_N))
		worst = maxf(worst, absf((j["R"] as Vector2).y - Chairs.FOOT) + absf((j["F"] as Vector2).y - Chairs.FOOT))
		middle = maxf(middle, absf(((j["F"] as Vector2).x + (j["R"] as Vector2).x) * 0.5 - ((Chairs._joints(0.0)["F"] as Vector2).x + (Chairs._joints(0.0)["R"] as Vector2).x) * 0.5 * (1.0 - u)))
		var line := Chairs._hang(u)
		var l := 0.0
		for n in range(Chairs.LAP + 1, Chairs.LAP + Chairs.FREE + 1):
			l += (line[n] as Vector2).distance_to(line[n - 1])
		stretch = maxf(stretch, absf(l / Chairs.CLOTH - 1.0))
		for p: Vector2 in line:
			low = minf(low, p.y)
	check(worst < 0.0005 and middle < 0.01, "the canvas chair folds with its feet on the ground and every rail as long as it is (%.5f m)" % worst)
	check(stretch < 0.03 and low > 0.008, "...and its cloth never stretches (%.1f %%) nor touches the floor (%.3f m)" % [stretch * 100.0, low])
	worst = 0.0
	for i in 41:
		var at := Chairs.lounger_places(i / 40.0)
		var foot: Vector3 = at["Prop"] * Vector3(0, Chairs.PROP, 0)
		var top: Vector3 = at["Back"] * Vector3(0, Chairs.PROP_AT, -0.02)
		worst = maxf(worst, absf(foot.y - Chairs.RACK) + top.distance_to((at["Prop"] as Transform3D).origin))
		worst = maxf(worst, 0.0 if foot.z > -0.95 and foot.z < -0.55 else 1.0)
	check(worst < 0.0005, "the lounger's prop never leaves its back or its rack")
	for u: float in [0.0, 0.3, 1.0]:
		var w := Chairs.sling_weights(u)
		var sum := 0.0
		for x in w:
			sum += x
		check(absf(sum - (1.0 if u < 1.0 else 0.0)) < 0.001, "the cloth's stages add up at %.1f" % u)


func _sounds() -> void:
	var asked := {}
	for id: String in Pool.SPECS:
		var kind := Pool.act(id)
		for s: Array in (Pool.toggle_sounds(kind, true) + Pool.toggle_sounds(kind, false) if Pool.TOGGLES.has(kind) else Pool.sounds(kind)):
			asked[s[1]] = true
	var wrong := []
	for n: String in asked:
		var w := Sounds.get_sound(n) as AudioStreamWAV
		if w == null or w.data.size() < 1000:
			wrong.append(n)
	check(wrong.is_empty() and PoolSounds.ALL.all(func(n): return asked.has(n)), "every sound they ask for is there, and none is made for nothing (%d) %s" % [asked.size(), wrong])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n: String in PoolSounds.ALL:
		var b := PoolSounds.make(rng, n)
		var top := 0.0
		var bad := 0
		for x in b:
			top = maxf(top, absf(x))
			if is_nan(x):
				bad += 1
		if bad > 0 or top < 0.05 or top > 1.6 or absf(b[0]) > 0.12 or absf(b[b.size() - 1]) > 0.12:
			wrong.append("%s: peak %.2f, starts %.2f, ends %.2f, %d bad" % [n, top, b[0], b[b.size() - 1], bad])
	check(wrong.is_empty(), "...each of them sounds, starts and ends quietly, and stays in range %s" % [wrong])
