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
		for i in 115:
			SB.pose(t, acts, T * i / 115.0)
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


# The demon in the outhouse: hooves on the boards, knees and elbows joined, hands on their arms, at every moment he can be seen.
func _demon() -> void:
	var v: Node3D = PropLib.make_visual(OH.PROP)
	root.add_child(v)
	PropAnims.press(v, OH.PROP, 1)
	var acts: Dictionary = v.get_node("PropAnim")._p["acts"]
	var T: float = OH.TIME["o_peek"]
	var parts := ["Demon", "Head", "Eyes", "Hand"] + OH.LIMBS
	var apart := []
	var missing := []
	var out := []
	for i in 185:
		var t := T * i / 185.0
		OH.pose(OH.PROP, acts, t)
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
	check(missing.is_empty(), "the outhouse's demon: whenever any of him is there, all of him is %s" % [missing.slice(0, 3)])
	check(apart.is_empty(), "...nothing comes apart: hooves on the boards, knees, elbows and hands joined %s" % [apart.slice(0, 5)])
	check(out.is_empty(), "...and his knees stay inside, clear of the door %s" % [out.slice(0, 3)])
	v.free()
