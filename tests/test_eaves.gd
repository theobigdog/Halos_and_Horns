# What you see of a roof holds you up, eaves, cornices, awnings and all (Ted, Dec 20: "Props are held up by the same things
# demons are, overhangs included"; roof_solids.gd). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_eaves.gd
# Drops a loose prop, a demon and a disguise on an overhang of each building. (Dec 25: a disguise with its middle past the edge
# slides off, as a real prop does, unless its player holds Ctrl: tipping.gd. So Ctrl is held, and without it a disguise must
# end just as a real prop put on the very spot it came down on.) Checks every building's drawn roof against its
# solid one, so a changed roof says so (run tools/make_roof_solids.gd again); and that nobody is kept off a roof they
# could cross, or out of a doorway under one.
extends SceneTree

const RoofSolids = preload("res://scripts/roof_solids.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const ORG := Vector3(300, 0, 300)
const DRAWN := 1 << 19
# building -> a spot on an overhang with nothing under it: x, z, about how high (m)
# (great ribs over the Den, a yard railing round the tavern, horns, spikes, a broken roof's ragged edge and the pawn shop's jaws: too small or too steep to lie on. The rest: 4.5%)
const RAGGED := {"den": 0.31, "tavern": 0.07, "ruin": 0.085, "darkhouse": 0.06, "pawn_shop": 0.055}
const SPOTS := {
		"cottage": [3.53, 0.30, 2.35], "townhouse": [-2.40, 3.75, 4.17], "shop": [0.05, 4.07, 4.36],
		"music": [-0.03, -4.60, 4.46], "bakery": [-0.10, -6.10, 4.25], "classroom": [6.07, -3.40, 4.61],
		"demon_school": [-5.88, 5.05, 3.71], "demon_store": [5.65, 0.00, 4.87], "barn": [-0.28, 5.90, 10.21],
		"tavern": [1.63, 4.32, 3.16], "log_lodge": [-1.0, -3.9, 3.43], "halo_cafe": [0.0, 4.55, 5.92], "pawn_shop": [-4.00, 4.03, 2.69],
		"forge": [-6.95, -0.20, 7.35], "crooked_crypt": [0.40, -2.47, 7.34], "cloister": [-0.82, 10.23, 8.09],
		"lighthouse": [-0.25, -2.35, 7.31], "darkhouse": [-0.22, -2.25, 7.29], "butcher_shop": [6.03, 2.60, 2.04],
		"chapel": [-1.27, 6.55, 2.95], "den": [1.13, 5.80, 7.92], "ruin": [1.83, 1.60, 3.02],
}

var main: Node
var player: CharacterBody3D
var failures := 0


func _initialize() -> void:
	seed(20261220)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _faces(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is Node3D:
		if not (n as Node3D).visible or n.get_script() != null:
			return
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		var m := mi.get_active_material(0) if mi.mesh.get_surface_count() > 0 else null
		if not (m is ShaderMaterial and (m as ShaderMaterial).shader != null and ("blend_add" in (m as ShaderMaterial).shader.code or "unshaded" in (m as ShaderMaterial).shader.code)):
			for v in mi.mesh.get_faces():
				out.append(xf * v)
	for c in n.get_children():
		_faces(c, xf, out)


func _ray(from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask)
	q.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(q)


# (hopping, as someone who is stuck would)
func _walk(dir: Vector3, n: int) -> void:
	for i in n:
		player.pivot.rotation.y = wrapf(atan2(-dir.x, -dir.z) - player.rotation.y, -PI, PI)
		player.test_input = {"dir": Vector2(0, -1), "jump": i % 30 == 5}
		await physics_frame
	player.test_input = {}


func _run() -> void:
	await frames(5)
	main.start_practice()
	main.role = "demon"
	main.start_round()
	main.rescue_off = true
	player = main.player
	var slab := StaticBody3D.new()
	var scs := CollisionShape3D.new()
	scs.shape = BoxShape3D.new()
	(scs.shape as BoxShape3D).size = Vector3(80, 1, 80)
	slab.add_child(scs)
	main.world_root.add_child(slab)
	slab.global_position = ORG - Vector3(0, 0.5, 0)
	await frames(3)

	for kind: String in SPOTS:
		var b: Node3D = HB.make(kind, 0)
		main.world_root.add_child(b)
		b.global_position = ORG
		await frames(3)
		# ---- a prop, a demon, a disguise, on the overhang ----
		var s: Array = SPOTS[kind]
		var at := ORG + Vector3(s[0], float(s[2]) + 0.35, s[1])
		var least := []
		main._spawn_prop("books", at, Vector3.ZERO)
		var p: Node3D = main.props[main.props.size() - 1]
		await frames(1)
		main.knock_prop(p.get_meta("prop_index"), Vector3.ZERO)
		await frames(90)
		least.append(p.global_position.y - ORG.y)
		p.global_position.y -= 60.0
		var landed := Vector3.INF
		var stays := false
		for form: String in ["", "books", "books, let go"]:
			if player.possessed_type != "":
				player.unpossess()
			player.test_input = {"dir": Vector2.ZERO, "sneak": true} if form == "books" else {}
			player.global_position = ORG + Vector3(0, 40, 0)
			if form != "":
				player.force_possess("books")
			player.global_position = at
			player.velocity = Vector3.ZERO
			for i in 60:
				await frames(1)
				if form == "books, let go" and landed == Vector3.INF and player.is_on_floor():
					landed = player.global_position
			if form == "books, let go":
				stays = player.global_position.y - ORG.y > float(s[2]) - 0.25
			else:
				least.append(player.global_position.y - ORG.y)
		player.test_input = {}
		player.unpossess()
		player.global_position = ORG + Vector3(30, 0.1, 30)
		check(least.all(func(y: float) -> bool: return y > float(s[2]) - 0.25), "%s: its overhang holds up a loose prop, a demon and a disguise (at %.2f, %.2f, %.2f m; it is at %.2f)" % [kind, least[0], least[1], least[2], s[2]])
		var same := false
		for by: float in [0.0, 0.015]:   # (right on the edge: tipping.gd OUT gives a disguise 1 cm there, so the real one is tried 1.5 cm further in too)
			if landed == Vector3.INF or same:
				break
			main._spawn_prop("books", landed + Vector3.UP * 0.03 + ((at - landed) * Vector3(1, 0, 1)).limit_length(by), Vector3.ZERO)
			p = main.props[main.props.size() - 1]
			await frames(1)
			main.knock_prop(p.get_meta("prop_index"), Vector3.ZERO)
			await frames(90)
			same = stays == (p.global_position.y - ORG.y > float(s[2]) - 0.25)
			p.global_position.y -= 60.0
		check(same, "%s: without Ctrl a disguise %s, and so does a real prop on the same spot" % [kind, "stays up there" if stays else "slides off the edge"])
		# ---- the whole roof, as solid as it's drawn ----
		var f := PackedVector3Array()
		for ch in b.get_children():
			_faces(ch, Transform3D.IDENTITY, f)
		var db := StaticBody3D.new()
		db.collision_layer = DRAWN
		var dcs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(f)
		sh.backface_collision = true
		dcs.shape = sh
		db.add_child(dcs)
		main.world_root.add_child(db)
		db.global_position = ORG
		await frames(2)
		var all := 0
		var air := 0
		for ix in range(-90, 91):
			for iz in range(-90, 91):
				var top := ORG + Vector3(ix * 0.15 + 0.004, 60, iz * 0.15 + 0.003)
				var d := _ray(top, Vector3(top.x, 2.0, top.z), DRAWN)
				if d.is_empty() or (d["normal"] as Vector3).y < 0.6:
					continue
				all += 1
				var u := _ray(d["position"] + Vector3.UP * 0.12, d["position"] + Vector3.DOWN * 70.0, 1)
				if u.is_empty() or (d["position"] as Vector3).y - (u["position"] as Vector3).y > 0.15:
					air += 1
		check(all > 20 and float(air) / all < RAGGED.get(kind, 0.045), "%s: its roof is as solid as it's drawn (%.1f%% of it isn't)" % [kind, 100.0 * air / maxf(all, 1)])
		db.queue_free()
		b.queue_free()
		await frames(2)
	# ---- nothing it adds is in the way of a head ----
	var low := []
	for k: String in RoofSolids.DATA:
		var b := Marshalls.base64_to_raw(RoofSolids.DATA[k])
		for i in range(0, b.size() - 17, 18):
			var y := INF
			for c in 4:
				y = minf(y, b.decode_s16(i + 8 + c * 2) / 400.0)
			var thick := b.decode_s16(i + 16) / 400.0
			if y - thick < 1.4 or (y - thick < 1.75 and thick < 0.21):
				low.append("%s %.2f" % [k, y - thick])
	check(low.is_empty(), "nothing it adds hangs where a head might go by (%s)" % ", ".join(low.slice(0, 5)))
	# ---- nobody is shut in by it (a moulding round the Demon School's turret held a demon for good, Dec 21; the whole hunt,
	# beside every piece, is tools/free_roof_solids.gd) ----
	var school: Node3D = HB.make("demon_school", 0)
	main.world_root.add_child(school)
	school.global_position = ORG
	await frames(3)
	for x: float in [-1.6, 1.6]:
		player.global_position = ORG + Vector3(x, 11.9, 0)
		player.velocity = Vector3.ZERO
		await frames(10)
		await _walk(Vector3(-signf(x), 0, 0), 50)
		var was := player.global_position
		var far := 0.0
		for e in 8:
			await _walk(Vector3(cos(TAU * e / 8.0), 0, sin(TAU * e / 8.0)), 40)
			far = maxf(far, player.global_position.distance_to(was))
		check(was.y - ORG.y > 10.5 and far > 1.0, "a demon who walks up to the Demon School's turret gets away again (%.2f m, from %.2f m up)" % [far, was.y - ORG.y])
	school.queue_free()
	check(SPOTS.size() >= 20, "every walk-in building looked at (%d)" % SPOTS.size())

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
