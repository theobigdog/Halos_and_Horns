# The props of Dec 22: the volleyballs (sports_props.gd), the outhouse's demon, whole now (outhouse.gd), the toy digger that digs
# and the toy dump truck that tips (sandbox_props.gd). Budgets, boxes, the palette, a real one and a disguise alike, and what E
# does: every part where it belongs all the way through, back exactly where it began, pressed again half way too.
#   godot --headless -s res://tests/test_dec22_props.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const SP = preload("res://scripts/sports_props.gd")
const SB = preload("res://scripts/sandbox_props.gd")
const OH = preload("res://scripts/outhouse.gd")
const YP = preload("res://scripts/yard_props.gd")
const YS = preload("res://scripts/yard_shapes.gd")
const YU = preload("res://scripts/yard_umbrella.gd")
const YC = preload("res://scripts/yard_chair.gd")
const Cats = preload("res://scripts/palette_cats.gd")
const Menus = preload("res://scripts/creative_menus.gd")
const Sounds = preload("res://scripts/prop_anim_sounds.gd")
const Targets = preload("res://tools/prop_targets.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	_balls()
	_toys()
	_demon()
	_birdhouses()
	_umbrellas()
	_chairs()
	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func triangles(n: Node) -> int:
	var t := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		t += mi.mesh.get_faces().size() / 3
	return t


# Where a node inside `n` is, in n's own space, and whether it is seen.
func _where(n: Node3D, c: Node3D) -> Array:
	var xf := c.transform
	var on := c.visible
	var p := c.get_parent()
	while p != n:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
			on = on and (p as Node3D).visible
		p = p.get_parent()
	return [xf, on]


func _shown(n: Node3D) -> String:
	var out := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var w := _where(n, mi)
		if w[1]:
			out.append("%d %d %s" % [mi.mesh.get_instance_id(), mi.material_override.get_instance_id(), w[0]])
	return "\n".join(out)


func _box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var w := _where(n, mi)
		if not w[1]:
			continue
		for v in mi.mesh.get_faces():
			box = AABB((w[0] as Transform3D) * v, Vector3.ZERO) if first else box.expand((w[0] as Transform3D) * v)
			first = false
	return box


# What every prop here must be. `within`: how near its box must be to its collision shape's.
func _sound_prop(t: String, kit: GDScript, cat: String, within := 0.02) -> void:
	var a: Node3D = PropLib.make_visual(t)
	var b: Node3D = PropLib.make_visual(t)
	root.add_child(a)
	root.add_child(b)
	var wrong := []
	if triangles(a) >= 14000:
		wrong.append("%d triangles" % triangles(a))
	var box := _box(a)
	var size: Vector3 = PropLib.dims(t)
	if box.size.distance_to(size) > within or absf(box.get_center().x) > within * 0.5 or absf(box.get_center().z) > within * 0.5 or absf(box.position.y) > 0.006:
		wrong.append("%s in a box of %s" % [box, size])
	if Targets.shows(PropLib.TYPES[t]) < 0.15 or PropLib.is_small(t):
		wrong.append("%.3f m2 to hit" % Targets.shows(PropLib.TYPES[t]))
	if not PropLib.in_palette(t) or not cat in Cats.cats(t):
		wrong.append("palette %s" % [Cats.cats(t)])
	var rest := _shown(a)
	if rest != _shown(b):
		wrong.append("two of them differ")
	var kind := PropAnims.kind(t)
	var T: float = kit.TIME[kind]
	PropAnims.press(a, t, 1)
	var an: Node3D = a.get_node("PropAnim")
	var acts: Dictionary = an._p["acts"]
	kit.pose(t, acts, T * 0.45)
	if _shown(a) == rest or PropAnims.verb(t) == "":
		wrong.append("E does nothing")
	PropAnims.press(a, t, 2)   # (again, half way through)
	an._tool_act_at(T * 0.7)
	an._tool_act_at(T)
	if _shown(a) != rest:
		wrong.append("E doesn't end as it began")
	for s: Array in kit.sounds(kind):
		if (Sounds.get_sound(s[1]) as AudioStreamWAV).data.size() < 1000 or float(s[0]) >= T:
			wrong.append("sound %s" % [s])
	a.free()
	b.free()
	check(wrong.is_empty(), "%s: in budget, its box its own, in %s, E plays and ends as it began %s" % [t, cat, wrong])


func _balls() -> void:
	for t: String in ["sport_volleyball", "sport_volleyball_color"]:
		_sound_prop(t, SP, "Playground")
		check(PropLib.TYPES[t].get("round", false) and Menus.family("prop:" + t) == "Volleyball", "...it rolls, and is under Volleyball in Creative")
	var top := 0.0
	var low := INF
	var T: float = SP.TIME["s_float"]
	for i in 400:
		var y := SP.ball_at(T * i / 400.0, "s_float").x
		top = maxf(top, y)
		low = minf(low, y)
	check(top > SP.ball_at(float(SP.HOPS[0][0]) + float(SP.HOPS[0][1]) * 0.5).x + 0.2 and low >= 0.0 and SP.FLOATS[0][1] > SP.HOPS[0][1] * 1.4,
			"...it goes higher than the basketball (%.2f m) and hangs longer (%.2f s to %.2f), never into the floor" % [top, SP.FLOATS[0][1], SP.HOPS[0][1]])
	check(float(PropLib.TYPES["sport_volleyball"]["mass"]) < float(PropLib.TYPES["sport_basketball"]["mass"]) and float(PropLib.TYPES["sport_volleyball"]["mass"]) > float(PropLib.TYPES["sport_beachball"]["mass"]),
			"...lighter than the basketball, heavier than the beach ball")


func _toys() -> void:
	for t: String in SB.ACTS:
		_sound_prop(t, SB, "Playground", 0.03)
		# all through: nothing goes under the ground, nothing flies off
		var v: Node3D = PropLib.make_visual(t)
		root.add_child(v)
		PropAnims.press(v, t, 1)
		var acts: Dictionary = v.get_node("PropAnim")._p["acts"]
		var T: float = SB.TIME[SB.act(t)]
		var under := []
		var far := []
		var seen := {}
		var poked := []
		for i in 115:
			SB.pose(t, acts, T * i / 115.0)
			if t == "sandbox_dump_truck":   # (the sand stays on its own side of the tailgate, or goes under it)
				var gate: Transform3D = _where(v, acts["Gate"])[0].affine_inverse()
				for mi: MeshInstance3D in acts["Load"].find_children("*", "MeshInstance3D", true, false):
					for p in mi.mesh.get_faces():
						var q: Vector3 = gate * ((_where(v, mi)[0] as Transform3D) * p)
						if q.y > -0.145 and q.y < 0.005 and q.z < -0.015:
							poked.append("%.2f %s" % [T * i / 115.0, q])
			for n: String in acts:
				if (acts[n] as Node3D).visible:
					seen[n] = true
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				var w := _where(v, mi)
				var on := str(mi.name)
				if not w[1] or on == "Act_Pile":   # (the heap lies half in the ground, as sand does)
					continue
				var bb := (w[0] as Transform3D) * mi.get_aabb()
				if mi.name in ["BucketPlasticScoop", "TrimPlasticScoop"]:   # (turned: by its own corners)
					var lo := INF
					for p in mi.mesh.get_faces():
						lo = minf(lo, ((w[0] as Transform3D) * p).y)
					if lo < -0.012:
						under.append("%s %.3f at %.2f" % [on, lo, T * i / 115.0])
				elif not "Scoop" in on and not "Load" in on and bb.position.y < -0.012:
					under.append("%s %.3f at %.2f" % [on, bb.position.y, T * i / 115.0])
				if bb.end.y > 1.1 or absf(bb.get_center().x) > 0.8 or absf(bb.get_center().z) > 1.0:
					far.append("%s %s at %.2f" % [on, bb, T * i / 115.0])
		check(under.is_empty() and far.is_empty(), "%s: nothing goes into the ground or off anywhere on the way %s %s" % [t, under.slice(0, 4), far.slice(0, 4)])
		if t == "sandbox_dump_truck":
			check(poked.is_empty(), "...its sand never comes through the shut tailgate %s" % [poked.slice(0, 3)])
		check(seen.has("Pile") and seen.has("G0") and seen.has("G5"), "...the sand really spills")
		v.free()


# The bird: all of it or none; in the house it touches neither floor nor walls, and it goes through its door, not the wood.
func _birdhouses() -> void:
	for t: String in ["yard_birdhouse_cedar", "yard_birdhouse_barn", "yard_birdhouse_cottage"]:
		_sound_prop(t, YP, "Decorations")
		var v: Node3D = PropLib.make_visual(t)
		root.add_child(v)
		PropAnims.press(v, t, 1)
		var acts: Dictionary = v.get_node("PropAnim")._p["acts"]
		var T: float = YP.TIME["y_bird"]
		var wrong := []
		var most := 0.0
		for i in 157:
			var at := T * i / 157.0
			YP.pose(t, acts, at)
			var on := ["Bird", "Head", "Jaw"].filter(func(p: String) -> bool: return (acts[p] as Node3D).visible)
			if on.size() == 1 or on.size() == 2:
				wrong.append("%.2f only %s" % [at, on])
			if on.is_empty():
				continue
			for p: String in on:
				var xf: Transform3D = acts[p].transform
				for mi: MeshInstance3D in acts[p].find_children("*", "MeshInstance3D", true, false):
					for q in mi.mesh.get_faces():
						var w := xf * q   # (in the house's own space: the wall's face is at BH_D / 2)
						var front: float = YS.BH_D * 0.5
						if w.z < front - YS.BH_TH and (w.y < YS.BH_FOOT + 0.006 or absf(w.x) > YS.BH_W * 0.5 - YS.BH_TH or w.z < -front + YS.BH_TH):
							wrong.append("%.2f %s in the wood at %s" % [at, p, w])
						elif w.z >= front - YS.BH_TH and w.z <= front + 0.009 and Vector2(w.x, w.y).distance_to(YS.BH_HOLE) > YS.BH_HOLE_R:
							wrong.append("%.2f %s in the door's edge at %s" % [at, p, w])
						most = maxf(most, w.z - front)
		check(wrong.is_empty() and most > 0.06, "...the bird comes %.0f cm out of its door and touches no wood %s" % [most * 100.0, wrong.slice(0, 4)])
		check(Menus.family("prop:" + t) == "Birdhouse", "...and is under Birdhouse in Creative")
		v.free()


# What stays as it was left: E goes there, E again comes back, exactly; pressed half way it turns round from where it is;
# a placed one that starts the other way looks like one that was pressed; a real one and a disguise alike. `at(node)`: how open.
func _toggles(t: String, cat: String, family: String) -> void:
	var wrong := []
	var a: Node3D = PropLib.make_visual(t)
	var b: Node3D = PropLib.make_visual(t)
	root.add_child(a)
	root.add_child(b)
	if triangles(a) >= 14000:
		wrong.append("%d triangles" % triangles(a))
	if Targets.shows(PropLib.TYPES[t]) < 0.15 or PropLib.is_small(t):
		wrong.append("%.3f m2 to hit" % Targets.shows(PropLib.TYPES[t]))
	if not PropLib.in_palette(t) or not cat in Cats.cats(t) or Menus.family("prop:" + t) != family:
		wrong.append("palette %s %s" % [Cats.cats(t), Menus.family("prop:" + t)])
	var open := _shown(a)
	if open != _shown(b):
		wrong.append("two of them differ")
	var kind := PropAnims.kind(t)
	PropAnims.press(a, t, 1)
	var an: Node3D = a.get_node("PropAnim")
	an._toggle_at(0.5, 1.0, 0.0)
	if _shown(a) == open or an._p["open"] <= 0.0 or an._p["open"] >= 1.0:
		wrong.append("half way it is %s" % an._p["open"])
	an._toggle_at(1.0, 1.0, 0.0)
	var shut := _shown(a)
	PropAnims.press(a, t, 2)
	an._toggle_at(0.4, 0.0, 1.0)
	var part: float = an._p["open"]
	PropAnims.press(a, t, 3)   # (again, on its way up: back down from there)
	an._toggle_at(0.0, part, 0.0)
	if absf(an._p["open"] - part) > 0.001:
		wrong.append("it jumps from %.2f to %.2f" % [part, an._p["open"]])
	an._toggle_at(1.0, part, 0.0)
	if _shown(a) != shut:
		wrong.append("shut twice, it differs")
	PropAnims.press(a, t, 4)
	an._toggle_at(1.0, 0.0, 1.0)
	if _shown(a) != open:
		wrong.append("open again, it differs")
	var placed: Node3D = PropLib.make_visual(PropLib.with_state(t, 1))
	root.add_child(placed)
	if _shown(placed) != shut or shut == open:
		wrong.append("one placed shut isn't as one pressed shut")
	if not PropAnims.has_state(t) or PropAnims.state_name(t, 0) == PropAnims.state_name(t, 1) or PropAnims.verb(t) == "":
		wrong.append("no names for its states")
	for way: bool in [true, false]:
		if YP.toggle_sounds(kind, way).is_empty():
			wrong.append("no sound")
		for s: Array in YP.toggle_sounds(kind, way):
			if (Sounds.get_sound(s[1]) as AudioStreamWAV).data.size() < 1000 or float(s[0]) >= 1.0:
				wrong.append("sound %s" % [s])
		var last := YP.ease_of(kind, way, 0.0)
		for i in range(1, 51):
			var now := YP.ease_of(kind, way, i / 50.0)
			if now < last - 1e-6 or now - last > 0.12:
				wrong.append("jerky at %.2f" % (i / 50.0))
			last = now
		if YP.ease_of(kind, way, 0.0) != 0.0 or not is_equal_approx(last, 1.0):
			wrong.append("doesn't get there")
	for v: Node3D in [a, b, placed]:
		v.free()
	check(wrong.is_empty(), "%s: in budget, in %s, stays open or shut as it was left, everywhere alike %s" % [t, cat, wrong])


# The umbrella's own shape: the bending parts face the right way at every stage, the cloth covers its frame, everything is
# clear of the ground, and its solid is a pole you can stand beside.
func _umbrellas() -> void:
	for look: String in YU.LOOKS:
		_toggles("yard_umbrella_" + look, "Playground", "Beach umbrella")
	var t := "yard_umbrella_red"
	var d: Dictionary = PropLib.TYPES[t]
	var v: Node3D = PropLib.make_visual(t)
	var wrong := []
	for part: String in ["Canopy", "Frame"]:
		var st: Array = (v.find_child("Act_" + part, true, false) as Node).get_meta("stages")
		if (st[0] as Mesh).get_blend_shape_count() + (st[1] as Mesh).get_blend_shape_count() != 0:
			wrong.append("a mesh at rest bends")
		for i in YU.KEYS + 1:
			var arr: Array = YU._canopy(1.0 - float(i) / YU.KEYS, "red") if part == "Canopy" else YU._frame(1.0 - float(i) / YU.KEYS)
			var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var x: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var bad := 0
			for q in range(0, x.size(), 3):
				var f := (p[x[q + 2]] - p[x[q]]).cross(p[x[q + 1]] - p[x[q]])
				if f.length() > 1e-7 and f.normalized().dot(n[x[q]] + n[x[q + 1]] + n[x[q + 2]]) < -0.2:
					bad += 1
			for q in p:
				if not q.is_finite() or q.y < 0.7 or q.y > 2.3:
					bad += 1
			if bad > 0:
				wrong.append("%s stage %d: %d wrong" % [part, i, bad])
	for i in 41:   # (its stretchers keep their length, its collar stays on the pole above the join)
		var y := YU.collar(i / 40.0)
		if is_nan(y) or y < 1.05 or y > 1.9:
			wrong.append("collar at %.2f" % y)
	check(wrong.is_empty(), "...the cloth and the frame are sound at every stage of folding %s" % [wrong.slice(0, 4)])
	var wide := 0.0
	var low := INF
	for q in ((v.find_child("Act_Canopy", true, false) as MeshInstance3D).mesh.get_faces()):
		wide = maxf(wide, Vector2(q.x, q.z).length())
		low = minf(low, q.y)
	check(d["shape"] == "cylinder" and float(d["radius"]) < 0.3 and PropLib.is_fixed(t) and wide > 0.9 and low > 1.45,
			"...%.2f m across, its hem %.2f m up; solid only at its foot and pole, open or furled" % [wide * 2.0, low])
	var kept: float = load("res://scripts/main.gd")._reach(t)
	check(kept >= wide and kept < wide + 0.05, "...the scatter keeps all of its cloth clear of other props (%.2f m of %.2f)" % [kept, wide])
	v.free()


# The folding chair: open or folded it fills the box its type says, over its own spot; all four feet are on the ground at every
# stage, the legs only ever come together, and the seat never goes through the back.
func _chairs() -> void:
	for look: String in YC.LOOKS:
		_toggles("yard_chair_" + look, "Furniture", "Folding chair")
	var t := "yard_chair_black"
	var folded := PropLib.with_state(t, 1)
	var wrong := []
	for w: String in [t, folded]:
		var v: Node3D = PropLib.make_visual(w)
		root.add_child(v)
		var box := _box(v)
		var size: Vector3 = PropLib.dims(w)
		if (box.size - size).abs()[(box.size - size).abs().max_axis_index()] > 0.004 or absf(box.get_center().x) > 0.003 or absf(box.get_center().z) > 0.003 or absf(box.position.y) > 0.002:
			wrong.append("%s: %s in a box of %s" % [w, box, size])
		v.free()
	check(wrong.is_empty() and PropLib.dims(folded).z < PropLib.dims(t).z * 0.4 and is_equal_approx(PropLib.dims(PropLib.with_state(PropLib.scaled(t, 2.0), 1)).z, PropLib.dims(folded).z * 2.0),
			"...open and folded, it fills its own box, folded a slim one %s" % [wrong])
	var v: Node3D = PropLib.make_visual(t)
	root.add_child(v)
	PropAnims.press(v, t, 1)
	var acts: Dictionary = v.get_node("PropAnim")._p["acts"]
	var last := INF
	for i in 41:
		var u := 1.0 - i / 40.0
		YP.toggle(t, acts, u)
		for part: String in ["Frame", "Rear"]:
			var low := [INF, INF]   # (left, right)
			for mi: MeshInstance3D in acts[part].find_children("*", "MeshInstance3D", true, false):
				var xf: Transform3D = _where(v, mi)[0]
				for p in mi.mesh.get_faces():
					var q := xf * p
					low[int(q.x > 0.0)] = minf(low[int(q.x > 0.0)], q.y)
			if absf(low[0]) > 0.0015 or absf(low[1]) > 0.0015:
				wrong.append("%s feet at %s, %.2f open" % [part, low, u])
		var gap: float = (acts["Frame"] as Node3D).position.z - (acts["Rear"] as Node3D).position.z
		if gap > last or gap < 0.09:
			wrong.append("its legs %.3f apart, %.2f open" % [gap, u])
		last = gap
		var into: Transform3D = (acts["Frame"] as Node3D).transform.affine_inverse() * (acts["Seat"] as Node3D).transform
		for mi: MeshInstance3D in acts["Seat"].find_children("*", "MeshInstance3D", true, false):
			for p in mi.mesh.get_faces():
				var q := into * p   # (up the tube, and out of its front: the back's panel begins at 0.68)
				if (q.y > 0.67 and q.z < 0.006) or (absf(q.x) > YC.HALF - YC.R and absf(p.y) > 0.006):
					wrong.append("the seat in the frame at %s, %.2f open" % [q, u])
	check(wrong.is_empty(), "...on its four feet all the way, its seat clear of its back and its frame %s" % [wrong.slice(0, 4)])
	v.free()


# The demon in the outhouse: hooves on the boards, knees and elbows joined, hands on their arms, at every moment he can be seen.
func _demon() -> void:
	for p: Array in OH.PROPS:   # (every look has him: Dec 23)
		_demon_in(p[0])


func _demon_in(type: String) -> void:
	var v: Node3D = PropLib.make_visual(type)
	root.add_child(v)
	PropAnims.press(v, type, 1)
	var acts: Dictionary = v.get_node("PropAnim")._p["acts"]
	var T: float = OH.TIME["o_peek"]
	var parts := ["Demon", "Head", "Eyes", "Hand"] + OH.LIMBS
	var apart := []
	var missing := []
	var out := []
	for i in 185:
		var t := T * i / 185.0
		OH.pose(type, acts, t)
		var on := parts.filter(func(p: String) -> bool: return (acts[p] as Node3D).visible)
		if on.is_empty():
			continue
		if on.size() != parts.size():
			missing.append("%.2f %s" % [t, on])
			continue
		var at := func(p: String, q: Vector3) -> Vector3: return (acts[p] as Node3D).transform * q
		var house: Transform3D = acts["Feet"].transform
		for j: Array in [["ThighL", Vector3(0, -OH.THIGH, 0), "ShinL", Vector3.ZERO], ["ThighR", Vector3(0, -OH.THIGH, 0), "ShinR", Vector3.ZERO],
				["ArmL", Vector3(0, -OH.ARM, 0), "ForeL", Vector3.ZERO], ["ArmR", Vector3(0, -OH.ARM, 0), "ForeR", Vector3.ZERO],
				["ForeL", Vector3(0, -OH.FORE, 0), "HandL", Vector3(-0.03, 0, -0.085)], ["ForeR", Vector3(0, -OH.FORE, 0), "Hand", Vector3(-0.03, 0, -0.085)],
				["ThighL", Vector3.ZERO, "Demon", Vector3(-0.07, 0.095, 0.005)], ["ThighR", Vector3.ZERO, "Demon", Vector3(0.07, 0.095, 0.005)]]:
			var gap: float = (at.call(j[0], j[1]) as Vector3).distance_to(at.call(j[2], j[3]))
			if gap > 0.012:
				apart.append("%s-%s %.3f at %.2f" % [j[0], j[2], gap, t])
		for s in 2:
			var gap: float = (at.call("Shin" + ["L", "R"][s], Vector3(0, -OH.SHIN, 0)) as Vector3).distance_to(house * (OH.FEET[s] as Vector3))
			if gap > 0.012:
				apart.append("hoof %d %.3f at %.2f" % [s, gap, t])
		var knee: Vector3 = house.affine_inverse() * (at.call("ShinR", Vector3.ZERO) as Vector3)
		if knee.z > float(OH.SMALL["d"]) * 0.5 - 0.06:
			out.append("%.2f %s" % [t, knee])
	check(missing.is_empty(), "%s's demon: whenever any of him is there, all of him is %s" % [type, missing.slice(0, 3)])
	check(apart.is_empty(), "...nothing comes apart: hooves on the boards, knees, elbows and hands joined %s" % [apart.slice(0, 5)])
	check(out.is_empty(), "...and his knees stay inside, clear of the door %s" % [out.slice(0, 3)])
	v.free()
