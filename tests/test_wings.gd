# Demons' wings (Ted, Dec 20: the folded ones "look weird in multiple models", and "in the wardrobe... wings out and
# open"): for every demon that has wings, standing and crouched, the shut wing lies down the back (nothing in front of
# the shoulders, nothing up beside or over the head, much narrower than open), it opens and shuts smoothly, moving
# leaves the shape off, the Wardrobe's bodies keep theirs open, and angels' have no such shape.
#   godot --headless -s res://tests/test_wings.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const DT := 1.0 / 60.0
# (model units, the tall rig: shoulders 1.75, chin about 1.96, crown 2.3; the back is -z)
const TOP := 2.02        # the wrist's claw at most
const FRONT := -0.04     # nothing of a wing further forward than this above the shoulders
const FINS := ["DeepLure", "DeepLureVesper"]   # lionfish fans: they fold back, they can't close (wing_motion.gd SHUT_FINS)

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func body(role: String, head: String, upper := "", lower := "") -> Node3D:
	var s = load(Characters.TALL[head])
	return Bodies.make(role, {"head": head, "upper": upper if upper != "" else head, "lower": lower if lower != "" else head,
			"crown": s.CROWN if s.CROWN != "" else Characters.default_outfit(role)["crown"], "skin": "natural", "trail": ""})


func start(b: Node3D) -> void:
	get_root().add_child(b)
	b.set_process(false)
	var ap: AnimationPlayer = b.anim
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	b._sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	b._wm._event_in = 1000.0


func step(b: Node3D, n: int, vel := Vector3.ZERO) -> float:
	var jump := 0.0
	for i in n:
		b.position += vel * DT
		var was: float = b._wm._fold
		b.anim.advance(DT)
		b._process(DT)
		b._sk.advance(DT)
		jump = maxf(jump, absf(b._wm._fold - was))
	return jump


# Every point of the wings as drawn, in the chest's own space (model units), so a crouch reads as standing does.
func wing_points(b: Node3D) -> PackedVector3Array:
	var sk: Skeleton3D = b._sk
	var c := sk.find_bone("chest")
	var to: Transform3D = (sk.global_transform * sk.get_bone_global_pose(c) * sk.get_bone_global_rest(c).affine_inverse()).affine_inverse()
	var out := PackedVector3Array()
	for mi: MeshInstance3D in b.wings.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.get_parent().name == "Tatters":   # (the Mummy's loose strips swing by themselves)
			continue
		var on := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
		var xf := to * (on.global_transform if on != null else mi.global_transform)
		var poses := []
		if on != null:
			for k in mi.skin.get_bind_count():
				poses.append(on.get_bone_global_pose(mi.skin.get_bind_bone(k)) * mi.skin.get_bind_pose(k))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var f := mi.get_blend_shape_value(0) if mi.get_blend_shape_count() > 0 else 0.0
			var sv: PackedVector3Array = mi.mesh.surface_get_blend_shape_arrays(s)[0][Mesh.ARRAY_VERTEX] if f > 0.0 else v
			var nb: int = a[Mesh.ARRAY_BONES].size() / v.size() if on != null else 0
			for i in range(0, v.size(), 3):
				var p := v[i].lerp(sv[i], f)
				if nb > 0:
					var q := Vector3.ZERO
					for j in nb:
						var w: float = a[Mesh.ARRAY_WEIGHTS][i * nb + j]
						if w > 0.0:
							q += (poses[a[Mesh.ARRAY_BONES][i * nb + j]] * p) * w
					p = q
				out.append(xf * p)
	return out


# [highest, furthest forward above the shoulders, widest, any point not a number]
func measure(b: Node3D) -> Array:
	var top := -INF
	var front := -INF
	var wide := 0.0
	var bad := false
	for p in wing_points(b):
		bad = bad or not p.is_finite()
		top = maxf(top, p.y)
		wide = maxf(wide, absf(p.x))
		if p.y > 1.8:
			front = maxf(front, p.z)
	return [top, front, wide, bad]


# (sneaking, the wings ride out part of the chest's rocking: a little more room)
func shut_ok(m: Array, fins: bool, room := 0.0) -> bool:
	return not m[3] and m[1] < FRONT + room * 0.5 and (fins or m[0] < TOP + room)


# A surface's points as drawn, a triangle at a time.
func drawn(mi: MeshInstance3D, s: int) -> PackedVector3Array:
	var on := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
	var poses := []
	if on != null:
		for j in mi.skin.get_bind_count():
			poses.append(on.get_bone_global_pose(mi.skin.get_bind_bone(j)) * mi.skin.get_bind_pose(j))
	var a := mi.mesh.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f := mi.get_blend_shape_value(0) if mi.get_blend_shape_count() > 0 else 0.0
	var sv: PackedVector3Array = mi.mesh.surface_get_blend_shape_arrays(s)[0][Mesh.ARRAY_VERTEX] if f > 0.0 else v
	var nb: int = a[Mesh.ARRAY_BONES].size() / v.size() if on != null else 0
	var xf := on.global_transform if on != null else mi.global_transform
	var out := PackedVector3Array()
	for i in v.size():
		var p := v[i].lerp(sv[i], f)
		if nb > 0:
			var q := Vector3.ZERO
			for j in nb:
				var w: float = a[Mesh.ARRAY_WEIGHTS][i * nb + j]
				if w > 0.0:
					q += (poses[a[Mesh.ARRAY_BONES][i * nb + j]] * p) * w
			p = q
		out.append(xf * p)
	var idx = a[Mesh.ARRAY_INDEX]
	if idx == null or idx.is_empty():
		return out
	var each := PackedVector3Array()
	for i in idx:
		each.append(out[i])
	return each


# Seen from behind (the bodies look to -z): how much of the wings' bones has the skin over it, 0 to 1.
func hidden_bones(b: Node3D) -> float:
	var skin := PackedVector3Array()
	var bone := PackedVector3Array()
	for mi: MeshInstance3D in b.wings.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var uv = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
			if uv != null and b._wm.WingFold._is_skin(uv):
				skin.append_array(drawn(mi, s))
			elif mi.skin != null:
				bone.append_array(drawn(mi, s))
	if skin.is_empty():
		return 0.0
	# the skin's nearest point to somebody behind, per square centimetre
	const CELL := 0.01
	var near := {}
	for t in range(0, skin.size(), 3):
		var p := skin[t]
		var q := skin[t + 1] - p
		var r := skin[t + 2] - p
		var n := maxi(1, ceili(maxf(maxf(Vector2(q.x, q.y).length(), Vector2(r.x, r.y).length()), Vector2(q.x - r.x, q.y - r.y).length()) / CELL * 1.5))
		for i in n + 1:
			for j in n + 1 - i:
				var w := p + q * (float(i) / n) + r * (float(j) / n)
				var c := Vector2i(floori(w.x / CELL), floori(w.y / CELL))
				near[c] = maxf(near.get(c, -INF), w.z)
	var all := 0.0
	var hid := 0.0
	for t in range(0, bone.size(), 3):
		var face := (bone[t + 2] - bone[t]).cross(bone[t + 1] - bone[t]).z
		if face <= 0.0:
			continue
		var c := (bone[t] + bone[t + 1] + bone[t + 2]) / 3.0
		all += face
		if near.get(Vector2i(floori(c.x / CELL), floori(c.y / CELL)), -INF) > c.z + 0.004:
			hid += face
	return hid / maxf(all, 1e-9)


func _run() -> void:
	for v in (Characters as Script).get_script_constant_map().values():
		if v is Script and "force_owned" in v:
			v.force_owned = true   # (the owner-only set's demon too)
	var seen := {}
	var bad := []
	var stiff := []
	var moving := []
	var jumpy := []
	var narrow := []
	var buried := []
	var n := 0
	for k: String in Characters.TALL:
		if load(Characters.TALL[k]).ROLE != "demon":
			continue
		var b := body("demon", k)
		if b.wings.get_child_count() == 0:
			b.free()
			continue
		var fins := k in FINS
		start(b)
		await process_frame
		step(b, 30)
		var stand := measure(b)
		b.crouching = true
		step(b, 40)
		var low := measure(b)
		step(b, 30, Vector3(0, 0, -2.5))
		var sneak := measure(b)
		b.crouching = false
		for e in [["standing", stand], ["crouched", low], ["sneaking", sneak]]:
			if not shut_ok(e[1], fins, 0.17 if e[0] == "sneaking" else 0.0):
				bad.append("%s %s %s" % [k, e[0], e[1]])
		step(b, 40)
		var j := step(b, 60, Vector3(0, 0, -6.5))
		if not fins and b._wm._fold > 0.02:
			moving.append("%s running %.2f" % [k, b._wm._fold])
		# (Ted, Dec 31: "the boney-spine parts... are clipping into the fleshy part": half of every wing's bones were behind the skin)
		step(b, 50, Vector3(0, 0, -6.5))
		var hid := hidden_bones(b)
		if hid > (0.5 if load(Characters.TALL[k]).resource_path.contains("/sara/") else 0.4):
			buried.append("%s %.2f" % [k, hid])
		j = maxf(j, step(b, 60))
		b.flying = true
		j = maxf(j, step(b, 60))
		if not fins and b._wm._fold > 0.02:
			moving.append("%s flying %.2f" % [k, b._wm._fold])
		b.flying = false
		j = maxf(j, step(b, 90))
		if j > 0.2:
			jumpy.append("%s %.2f" % [k, j])
		if not fins and b._wm._fold < 0.97:
			stiff.append("%s %.2f" % [k, b._wm._fold])
		b.wings_open = true
		step(b, 3)
		var open := measure(b)
		if b._wm._fold > 0.001 or open[2] < stand[2] * 1.5:
			narrow.append("%s fold %.2f, %.2f wide (shut %.2f)" % [k, b._wm._fold, open[2], stand[2]])
		n += 1
		b.free()
	check(n > 35 and bad.is_empty(), "%d winged demons, standing, crouched and sneaking: the shut wings lie down the back, none over the head or in front of the shoulders %s" % [n, bad])
	check(moving.is_empty(), "running and flying they are open as they were %s" % [moving])
	check(jumpy.is_empty() and stiff.is_empty(), "...opening and shutting again smoothly %s %s" % [jumpy, stiff])
	check(buried.is_empty(), "running, a wing's bones lie on its skin, not under it %s" % [buried])
	check(narrow.is_empty(), "the Wardrobe's bodies (wings_open) spread them at once %s" % [narrow])
	# the pieces mix: the upper body's wings on another's head and legs
	var mixed := []
	for m in [["GloatImp", "ElementalWater", "Krampus"], ["FallenPaladin", "MummyDemon", "GloatImp"], ["Jess", "HellReceptionist", "DeepLure"]]:
		var b := body("demon", m[0], m[1], m[2])
		start(b)
		await process_frame
		step(b, 30)
		if not shut_ok(measure(b), false):
			mixed.append("%s %s" % [m, measure(b)])
		b.free()
	check(mixed.is_empty(), "...on mixed outfits too %s" % [mixed])
	# the bodies the pictures are taken of
	var a := body("angel", "TallKnight")
	start(a)
	await process_frame
	step(a, 10)
	check(a.wings.find_children("*", "MeshInstance3D", true, false).all(func(x): return x.get_blend_shape_count() == 0) and a._wm._fold == 0.0,
		"angels' wings have no shut shape")
	a.free()
	var src := FileAccess.get_file_as_string("res://scripts/outfit_thumbs.gd")
	var ward = load("res://scripts/wardrobe.gd").Preview.new()
	get_root().add_child(ward)
	ward.show_outfit("demon", Characters.default_outfit("demon"))
	var on = ward.model if ward.model != null else ward._next
	check(on != null and on.wings_open == true and src.contains("model.set(\"wings_open\", true)"), "the Wardrobe's and the shrine's preview and every picture show them open")
	ward.queue_free()
	await process_frame
	print("\n%s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
