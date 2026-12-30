# The chairs for the deck and the poolside and the pool toys (pool_props.gd), Dec 24: budgets, sizes as declared, big enough to
# hide as, in the palette and in one row with their other colors, E actions that end exactly as they began, chairs that stay
# folded or flat, a cloth that keeps its length all the way down, and sounds that are there and not too loud. The printed
# loungers' cloth lies unstretched and runs on from cushion to cushion; the marimba chair's mallets strike the slat that sounds
# as it sounds, touch nothing else, and are never there but while E plays. The devil ducky has two laughs, by turns, and jerks at each
# quack just when it is heard. Headless:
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
const FineKit = preload("res://scripts/fine_kit.gd")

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
	_prints()
	for id: String in Pool.SPECS:
		if Pool.act(id) == "p_slats":
			_mallets(id)
	await _played("pool_deck_coral")
	_tune()
	_laughs()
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
	check(Pool.SPECS.size() == 30 and Pool.types().keys().all(func(id): return PropLib.TYPES.has(id)), "30 pool props, all of them in the game")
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
				if not mi.visible:   # (hidden just then: the deck chair's mallets)
					last.erase(mi)
					continue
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
				if not mi.has_meta("first"):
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


# The two printed loungers: the plain ones' shape to the last triangle, their cloth neither stretched nor squeezed over the rolled
# edges, and one length of it from the seat on up the back.
func _prints() -> void:
	var plain: Node3D = Pool.make("pool_lounger_teak")
	for id: String in ["pool_lounger_leaves", "pool_lounger_lemons"]:
		var v: Node3D = Pool.make(id)
		var cloth: Array = v.find_children("m_*_x_jungle", "MeshInstance3D", true, false) + v.find_children("m_*_x_lemons", "MeshInstance3D", true, false)
		check(triangles(v) == triangles(plain) and Pool.built_size(id).is_equal_approx(Pool.built_size("pool_lounger_teak")) and Pool.family(id) == Pool.family("pool_lounger_teak") and cloth.size() == 2,
				"%s: the plain ones' shape and row, with printed cloth on its seat and its back" % id)
		var all := 0.0
		var off := 0.0
		var most := 1.0
		var ends := {}
		for mi: MeshInstance3D in cloth:
			var a := mi.mesh.surface_get_arrays(0)
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(p.size()))
			var part := String(mi.name).get_slice("_", 1)
			var facing := Vector3.UP if part == "Body" else Vector3.BACK
			for i in range(0, ix.size(), 3):
				var q := [ix[i], ix[i + 1], ix[i + 2]]
				if col[q[0]].a < 0.75:   # (the piping: plain)
					continue
				var e1 := p[q[1]] - p[q[0]]
				var e2 := p[q[2]] - p[q[0]]
				var area := e1.cross(e2).length()
				if area < 1e-8:
					continue
				# (how much longer or shorter the print is on the cloth, along and across: the two scales of the map from one to the other)
				var x := e1.normalized()
				var y := (e2 - x * e2.dot(x)).normalized()
				var m := Transform2D(Vector2(e1.length(), 0), Vector2(e2.dot(x), e2.dot(y)), Vector2.ZERO)
				var t := Transform2D(uv[q[1]] - uv[q[0]], uv[q[2]] - uv[q[0]], Vector2.ZERO) * m.affine_inverse()
				var s2 := t.x.length_squared() + t.y.length_squared()
				var det := absf(t.x.cross(t.y))
				var big := sqrt((s2 + sqrt(maxf(s2 * s2 - 4.0 * det * det, 0.0))) * 0.5)
				var small := det / maxf(big, 1e-6)
				all += area
				if big > 1.35 or small < 0.74:
					off += area
				if (e1.cross(e2)).normalized().dot(facing) < -0.3:   # (its under side)
					continue
				for n: int in q:   # (the print at its two ends; the pillow on the back reaches neither)
					var along := -p[n].z if part == "Body" else p[n].y
					var e: Array = ends.get(part, [along, uv[n].y, along, uv[n].y])
					if along < e[0] - 1e-5: e = [along, uv[n].y, e[2], e[3]]
					if along > e[2] + 1e-5: e = [e[0], e[1], along, uv[n].y]
					ends[part] = e
		check(all > 0.5 and off / all < 0.03, "...the print lies on it unstretched, rolled edges, seams and pillow too (%.1f %% of it is out by more than a quarter)" % (off / all * 100.0))
		var seat := Vector2(ends["Body"][1], ends["Body"][3]) if ends.has("Body") else Vector2.ZERO
		var back := Vector2(ends["Back"][1], ends["Back"][3]) if ends.has("Back") else Vector2.ZERO
		check(absf(seat.x) < 0.001 and seat.y > 1.05 and absf(back.x - seat.y) < 0.001 and back.y > seat.y + 0.73, "...and runs on where the back begins (%.2f to %.2f m, %.2f to %.2f m)" % [seat.x, seat.y, back.x, back.y])
		var mode: int = FineKit.material("x_jungle" if id.ends_with("leaves") else "x_lemons").get_shader_parameter("mode")
		check(cloth.all(func(mi): return (mi.material_override as ShaderMaterial).get_shader_parameter("mode") == mode) and mode in [175, 176], "...in a print of its own")
		v.free()
	plain.free()


const MALLETS := ["MalletL", "MalletR", "SparksL", "SparksR"]


# Whether any mesh of its mallets or their sparks could be drawn, or measured by whoever goes from mesh to mesh.
func _mallets_out(v: Node3D) -> int:
	var n := 0
	for part: String in MALLETS:
		var nd: Node3D = v.find_child("Act_" + part, true, false)
		for mi: MeshInstance3D in nd.find_children("*", "MeshInstance3D", true, false):
			if mi.visible or mi.is_visible_in_tree():
				n += 1
	return n


# How far a ball stands off a box round the origin (h its half sizes); under 0: how deep it is in it.
static func _off_box(p: Vector3, h: Vector3, r: float) -> float:
	var q := p.abs() - h
	return q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - r


func _mallets(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	var twin: Node3D = PropLib.make_visual(id)   # (a real one and somebody's disguise: the same make(), pressed the same)
	root.add_child(v)
	root.add_child(twin)
	var rest := _shown(v)
	check(MALLETS.all(func(p): return v.find_child("Act_" + p, true, false) != null) and _mallets_out(v) == 0, "%s: two mallets, and nothing of them shows or counts at rest" % id)
	PropAnims.press(v, id, 1)
	PropAnims.press(twin, id, 1)
	var an: Node3D = v.get_node("PropAnim")
	var acts: Dictionary = an._p["acts"]
	var T: float = Pool.TIME["p_slats"]
	var reach: float = Chairs.FACE + Chairs.YARN
	var size: Vector3 = Pool.SPECS[id][1]
	var wrong := []
	var near := 9.0        # how close a mallet comes to a slat it isn't striking right then, to the arms, to the other one
	var arms := 9.0
	var apart := 9.0
	var seen := 0
	var steps := 360
	for n in steps + 1:
		var t := T * n / steps
		an._tool_act_at(t)
		if n % 24 == 0:
			(twin.get_node("PropAnim") as Node3D)._tool_act_at(t)
			if _shown(v) != _shown(twin):
				wrong.append("two of them differ at %.2f" % t)
		var out := _mallets_out(v)
		seen = maxi(seen, out)
		var lines := []
		for h in 2:
			var nd: Node3D = acts[MALLETS[h]]
			if not nd.visible:
				continue
			var big := nd.transform.basis.get_scale().x
			var a := nd.transform.origin
			var b := nd.transform * Vector3(0, Chairs.STICK, 0)
			lines.append([a, b, big])
			for s in 61:   # (its head, then its stick bit by bit)
				var p := a.lerp(b, s / 60.0)
				var r := (Chairs.YARN if s == 0 else 0.0068 if s < 6 else 0.0047) * big
				for i in 7:
					var q: Vector3 = (acts["Slat%d" % i] as Node3D).transform.affine_inverse() * p
					var tall: float = Chairs.TALL[absi(i - 3)]
					near = minf(near, _off_box(q - Vector3(0, tall * 0.5, 0), Vector3((0.0625 + clampf(q.y, 0.0, tall) * tan(deg_to_rad(2.5))) * 0.5 - 0.0036, tall * 0.5, Chairs.FACE), r))
				arms = minf(arms, _off_box(Vector3(absf(p.x) - 0.304, p.y - 0.545, p.z - 0.023), Vector3(0.075, 0.0125, 0.38), r))
				if p.y - r < 0.42:
					wrong.append("down on the seat at %.2f" % t)
		if lines.size() == 2:
			var c := Geometry3D.get_closest_points_between_segments(lines[0][0], lines[0][1], lines[1][0], lines[1][1])
			apart = minf(apart, minf(c[0].distance_to(c[1]) - 0.0136, (lines[0][0] as Vector3).distance_to(lines[1][0]) - Chairs.YARN * 2.0))
			for w in 2:
				var on := Geometry3D.get_closest_point_to_segment(lines[w][0], lines[1 - w][0], lines[1 - w][1])
				apart = minf(apart, on.distance_to(lines[w][0]) - Chairs.YARN - 0.0068)
		if n % 6 == 0:   # (all of it inside the box one bumps into and shoots at, so nothing about its size can change)
			for part: String in MALLETS:
				var nd: Node3D = acts[part]
				for mi: MeshInstance3D in nd.get_children():
					if mi.visible:
						var box := _to(mi, v) * mi.mesh.get_aabb()
						if box.position.x < -size.x * 0.5 or box.position.y < 0.0 or box.position.z < -size.z * 0.5 or box.end.x > size.x * 0.5 or box.end.y > size.y or box.end.z > size.z * 0.5:
							wrong.append("%s out of its box at %.2f: %s" % [part, t, box])
	check(wrong.is_empty() and seen >= 4, "...E: both come out, inside the chair's own box, the same on a real one and a disguise %s" % [wrong.slice(0, 4)])
	check(near > -0.0006 and arms > 0.02 and apart > 0.01, "...they go through no slat (%.1f mm), no arm (%.0f mm) and not each other (%.0f mm)" % [near * 1000.0, arms * 1000.0, apart * 1000.0])
	check(_mallets_out(v) == 0 and _shown(v) == rest, "...and are gone at the end, all of it as it began")
	# each note: the mallet's head on the very slat whose sound it is, at that moment, off it two frames before and after
	var notes := Pool.sounds("p_slats")
	var off := 0.0
	wrong.clear()
	for s: Array in notes:
		var slat := int(String(s[1]).trim_prefix("p_bar_"))
		var gap := func(t: float, only := -1) -> Vector2:   # (how far the nearest mallet is from the slat, and which slat that mallet is at)
			an._tool_act_at(t)
			var best := Vector2(9, -1)
			for h in 2:
				var nd: Node3D = acts[MALLETS[h]]
				for i in 7:
					var q: Vector3 = (acts["Slat%d" % i] as Node3D).transform.affine_inverse() * nd.transform.origin
					if (only < 0 or only == i) and nd.visible and absf(q.x) < 0.03 and q.y > 0.3 and q.y < 0.533 and absf(q.z - reach) < best.x:
						best = Vector2(absf(q.z - reach), i)
			return best
		var hit: Vector2 = gap.call(float(s[0]), slat)
		off = maxf(off, hit.x)
		if hit.y != slat or hit.x > 0.003:
			wrong.append("%s at %.2f: %.3f m off" % [s[1], s[0], hit.x])
		for d: float in [-1.0 / 30.0, 1.0 / 30.0]:
			if (gap.call(float(s[0]) + d, slat) as Vector2).x < 0.02:
				wrong.append("%s at %.2f: still on it %.3f s from the note" % [s[1], s[0], d])
	check(wrong.is_empty() and notes.size() >= 8, "...each of its %d notes is struck on its own slat as it sounds (%.1f mm off at most) %s" % [notes.size(), off * 1000.0, wrong])
	# measured in the middle of it, as a disguise that is knocked over is: the same with the mallets as without
	an._tool_act_at(1.2)
	PropLib._corners.erase(id)
	var with := PropLib.corners(id, v, Transform3D())
	for part: String in MALLETS:
		for mi: MeshInstance3D in (acts[part] as Node3D).get_children():
			mi.visible = false
	PropLib._corners.erase(id)
	var without := PropLib.corners(id, v, Transform3D())
	PropLib._corners.erase(id)
	var differs := 0.0
	for i in 200:
		var tilt := Transform3D(Basis(Vector3(cos(i * 2.4), 0, sin(i * 2.4)), PI * i / 200.0), Vector3.ZERO)
		differs = maxf(differs, (PropLib.reaches(with, tilt) - PropLib.reaches(without, tilt)).length())
	check(with.size() > without.size() and differs < 0.001, "...and lying any way up it reaches no lower or higher with them (%.4f m)" % differs)
	v.free()
	twin.free()


# E for real, frame by frame: pressed again in the middle, played to its end, and the chair gone in the middle of the next.
func _played(id: String) -> void:
	var v: Node3D = PropLib.make_visual(id)
	root.add_child(v)
	var rest := _shown(v)
	PropAnims.press(v, id, 1)
	var an: Node3D = v.get_node("PropAnim")
	var most := 0
	while float(an._p["act_last"]) < 1.0:
		await process_frame
		most = maxi(most, _mallets_out(v))
	check(most >= 4 and _mallets_out(v) >= 2, "%s, played: the mallets are out (%d meshes)" % [id, most])
	PropAnims.press(v, id, 2)
	while float(an._p["act_last"]) < 0.0:
		await process_frame
	an._tool_act_at(0.0)
	check(_mallets_out(v) == 0, "...pressed again in the middle: it starts over with none")
	var tw: Tween = an._tw["tool"]
	while tw.is_valid() and tw.is_running():
		await process_frame
	check(_mallets_out(v) == 0 and _shown(v) == rest, "...played to its end: none left, and everything as it was")
	PropAnims.press(v, id, 3)
	while float(an._p["act_last"]) < 0.8:
		await process_frame
	var left: Array = v.find_children("*", "Node3D", true, false)
	v.queue_free()
	await process_frame
	await process_frame
	check(left.all(func(n): return not is_instance_valid(n)), "...taken away in the middle: nothing stays behind")


# The marimba: seven notes, the longest slat the lowest, each with its overtone two octaves up that dies long before it does, ringing
# on longer the lower it is; and a tune that comes home.
func _tune() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wrong := []
	var ring := {}
	for i in 7:
		var hz: float = PoolSounds.BARS[i]
		var b := PoolSounds.make(rng, "p_bar_%d" % i)
		var tone := func(f: float, from: float, to: float) -> float:   # (how much of f there is in that stretch)
			var c := 0.0
			var s := 0.0
			var n0 := int(from * PoolSounds.RATE)
			var n1 := mini(int(to * PoolSounds.RATE), b.size())
			for n in range(n0, n1):
				var w := 0.5 - 0.5 * cos(TAU * float(n - n0) / (n1 - n0))
				c += b[n] * w * cos(TAU * f * n / PoolSounds.RATE)
				s += b[n] * w * sin(TAU * f * n / PoolSounds.RATE)
			return sqrt(c * c + s * s) * 4.0 / (n1 - n0)
		var low: float = tone.call(hz, 0.005, 0.075)
		var two: float = tone.call(hz * 3.98, 0.005, 0.075)
		var later: float = tone.call(hz, 0.25, 0.35)
		var two_later: float = tone.call(hz * 3.98, 0.25, 0.35)
		ring[i] = later / low
		if low < 0.3 or two < low * 0.05 or two > low * 0.5 or two_later / two > ring[i] * 0.3 or b.size() < PoolSounds.RATE * 0.5:
			wrong.append("bar %d: %.2f, overtone %.2f, later %.2f and %.3f, %.2f s" % [i, low, two, later, two_later, float(b.size()) / PoolSounds.RATE])
		for j in 7:
			if absi(i - 3) < absi(j - 3) and hz >= float(PoolSounds.BARS[j]):   # (a longer slat is a lower one)
				wrong.append("slat %d is longer than %d and not lower" % [i, j])
			if hz < float(PoolSounds.BARS[j]) - 1.0 and ring.has(j) and ring[i] <= ring[j]:
				wrong.append("bar %d rings no longer than %d" % [i, j])
	check(wrong.is_empty(), "the deck chair is a marimba: seven bars, their overtone two octaves up gone first, the low ones ringing longest %s" % [wrong])
	var first: Array = Pool.TUNE[0]
	var last: Array = Pool.TUNE[-1]
	var octaves := log(float(PoolSounds.BARS[last[0]]) / float(PoolSounds.BARS[first[0]])) / log(2.0)
	var turns := true
	for i in range(1, Pool.TUNE.size() - 1):
		turns = turns and float(Pool.TUNE[i][1]) - float(Pool.TUNE[i - 1][1]) > 0.1
	check(absf(octaves - roundf(octaves)) < 0.01 and turns and float(last[1]) < Pool.TIME["p_slats"] - 0.6, "...and its tune ends on the note it set out from, with time to ring out")


# How loud a file is, in 1/100 s, 0 to 1 (of its loudest).
func _loud(s: AudioStream) -> PackedFloat32Array:
	var p := s.instantiate_playback()
	p.start(0.0)
	var hz := AudioServer.get_mix_rate()
	var got: PackedVector2Array = p.mix_audio(1.0, int(s.get_length() * hz))
	var out := PackedFloat32Array()
	var most := 0.0001
	for i in int(s.get_length() * 100.0):
		var sum := 0.0
		for j in range(int(i * hz / 100.0), mini(int((i + 1) * hz / 100.0), got.size())):
			sum += got[j].x * got[j].x
		out.append(sqrt(sum / (hz / 100.0)))
		most = maxf(most, out[-1])
	for i in out.size():
		out[i] /= most
	return out


# The devil ducky: two laughs that take turns, told by the number of the press alone, and its body goes with what is heard.
func _laughs() -> void:
	var id := "pool_ducky_devil"
	var turns := range(1, 7).map(func(n: int) -> Array: return Pool.sounds("p_laugh", n))
	check(Pool.act(id) == "p_laugh" and turns.all(func(l: Array) -> bool: return l.size() == 1) and turns[0] != turns[1] and turns[0] == turns[2] and turns[1] == turns[3] and turns[2] == turns[4] and turns[3] == turns[5],
			"the devil ducky has two laughs, by turns: %s" % [turns.map(func(l: Array) -> String: return l[0][1])])
	check(Pool.TURNS.keys() == ["p_laugh"] and Pool.TURNS["p_laugh"] == Pool.LAUGHS.size() and Pool.act("pool_ducky_yellow") == "p_squeak" and Pool.act("pool_ducky_angel") == "p_squeak", "...the yellow one and the angel squeak as ever")
	var v: Node3D = Pool.make(id)
	var acts := _acts(v)
	var rest := _shown(v)
	var size: Vector3 = Pool.SPECS[id][1]
	for n: int in [1, 2]:
		(acts["Body"] as Node3D).set_meta("n", n)
		var l: Array = Pool.laugh(n)
		var s := Sounds.get_sound(l[0])
		var loud := _loud(s)
		var T: float = Pool.TIME["p_laugh"]
		check(Pool.LAUGH_AT + s.get_length() < T, "%s: it has stopped before it stands still (%.2f of %.1f s)" % [l[0], Pool.LAUGH_AT + s.get_length(), T])
		# where it says a quack is, there is one, and between them it is quiet
		var weakest := 1.0
		var between := 0.0
		for i in (l[1] as Array).size():
			var q: Array = l[1][i]
			var top := 0.0
			for k in range(int(q[0] * 100.0), mini(int(q[1] * 100.0), loud.size())):
				top = maxf(top, loud[k])
			weakest = minf(weakest, top)
			if i > 0:
				var low := 1.0
				for k in range(int(l[1][i - 1][1] * 100.0) - 3, int(q[0] * 100.0) + 4):
					low = minf(low, loud[k])
				between = maxf(between, low)
		check(weakest > 0.2 and between < 0.13 and weakest > between * 2.0, "...%d quacks, each where it says (the softest %.2f, the pauses down to %.2f)" % [(l[1] as Array).size(), weakest, between])
		# ...and the body goes up at each and shudders, in time, all of it back in its place afterwards
		var together := 0
		var heard := 0
		var alone := 0
		var sunk := 0.0
		var jump := 0.0
		var out := 0.0
		var was := PackedVector3Array()
		for i in 271:
			var t := i / 100.0
			Pool.pose(id, acts, t)
			var up: bool = (acts["Body"] as Node3D).transform.basis.y.length() > 1.015
			var k := i - int(Pool.LAUGH_AT * 100.0)
			var now_loud := k >= 0 and k < loud.size() and loud[k] > 0.25
			heard += int(now_loud)
			together += int(now_loud and up)
			alone += int(up and not (range(maxi(k - 6, 0), mini(k + 7, loud.size())) as Array).any(func(j: int) -> bool: return loud[j] > 0.1))
			var now := PackedVector3Array()
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				var f := mi.mesh.get_faces()
				var xf := _to(mi, v)
				for q in range(0, f.size(), 11):
					now.append(xf * f[q])
			for q in now.size():
				sunk = minf(sunk, now[q].y)
				out = maxf(out, maxf(maxf(absf(now[q].x) - size.x * 0.5, absf(now[q].z) - size.z * 0.5), now[q].y - size.y))
				if not was.is_empty():
					jump = maxf(jump, now[q].distance_to(was[q]))
			was = now
		check(together > heard * 0.85 and alone == 0, "...it is up in %d of the %d hundredths it is loud in, and never without a quack" % [together, heard])
		check(_shown(v) == rest and sunk > -0.012 and jump < 0.06 and out < 0.13, "...never into the floor (%.3f m), never in a jerk (%.3f), never far out of its place (%.2f), and it ends exactly as it was" % [sunk, jump, out])
	v.free()


func _peak(w: AudioStreamWAV) -> float:
	var top := 0
	for i in range(0, w.data.size(), 2):
		top = maxi(top, absi(w.data.decode_s16(i)))
	return top / 32767.0


func _sounds() -> void:
	var asked := {"p_laugh_c": true}   # (its second one)
	for id: String in Pool.SPECS:
		var kind := Pool.act(id)
		for s: Array in (Pool.toggle_sounds(kind, true) + Pool.toggle_sounds(kind, false) if Pool.TOGGLES.has(kind) else Pool.sounds(kind)):
			asked[s[1]] = true
	var wrong := []
	for n: String in asked:
		var w := Sounds.get_sound(n)
		if w == null or w.get_length() < 0.02:
			wrong.append(n)
	for kit: String in ["carnival_props", "market_props"]:   # (theirs are from here too: the rubbing, since the float squeaks)
		for list: Array in load("res://scripts/%s.gd" % kit).SOUNDS.values():
			for s: Array in list:
				asked[s[1]] = true
	var big: AudioStreamWAV = Sounds.get_sound("p_squeak_big")
	var small := ["pool_ducky_yellow", "pool_ducky_angel"].map(func(id): return Pool.sounds(Pool.act(id)).map(func(s): return s[1]))   # (real ones, Dec 29)
	check(["pool_float_yellow", "pool_float_pink"].all(func(id): return Pool.sounds(Pool.act(id)).slice(0, 2).map(func(s): return s[1]) == ["p_squeak_big", "p_squeak_big2"]) and big.get_length() > 0.3
			and absf(_peak(big) - 0.64) < 0.01 and not small.any(func(l): return "p_squeak_big" in l or "p_squeak_big2" in l), "the ducky float squeaks like a big one: longer than a bath ducky, and no louder for it (%.2f s, peak %.2f); the bath duckies have their own %s" % [big.get_length(), _peak(big), small[0]])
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
