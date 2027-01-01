# Knocked props come to lie on, against or beside each other, never in each other (Jan 1: lockers shot over lay one inside the next). Rows of them
# are shot, kicked and blown about: how deep are any two in each other once all lie still? Then one that goes over onto another, or slides past a
# corner of it, as a real one, as a practice bot and as a player who look like it, and the other way round: onto somebody who looks like one.
#   godot --headless --fixed-fps 60 -s res://tests/test_piled.gd        (-- --table: only the numbers; --only=rows,onto,past,works)
extends "res://tests/test_shoves.gd"

const DEEP := 0.05           # m in each other that nobody sees
var table := false


func _run() -> void:
	await frames(5)
	table = "--table" in OS.get_cmdline_user_args()
	var only := ["rows", "onto", "past", "works"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	if "rows" in only:
		await _rows()
	if "onto" in only:
		await _onto()
	if "past" in only:
		await _past()
	if "works" in only:
		await _works()
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


const Settle = preload("res://scripts/prop_settle.gd")

# How deep are two of them in each other, by their true shapes (prop_settle.gd; the boxes the game goes by have air in them)? To half a cm, as far as 40 cm.
func _in(a: Node3D, b: Node3D) -> float:
	var s: RefCounted = Settle.new(main.get_world_3d() if main is Node3D else root.get_world_3d(), self)
	var on := [a, b].map(func(n: Node3D) -> Transform3D:
		var mid := drawn(n)
		return Transform3D(mid.basis, mid * Vector3(0.0, PropLib.height(_kind(n)) * -0.5, 0.0)))
	s.add("a", _kind(a), on[0], RID(), true)
	s.add("b", _kind(b), on[1], RID(), false)
	var k: Dictionary = s._bodies["a"]["kind"]
	s._skip_world.append_array(all_bodies())
	var no := [s._skip_world, [s._bodies["a"]["rid"]] as Array[RID]]
	if s._hits(k["slim"], on[0], no).is_empty():
		return 0.0
	var low := 0.0
	var high := 0.4
	while high - low > 0.005:
		var half := (low + high) * 0.5
		if s._stuck(k, on[0], no, half):
			low = half
		else:
			high = half
	return high


func all_bodies() -> Array[RID]:
	var out: Array[RID] = []
	for n in main.find_children("*", "CollisionObject3D", true, false):
		out.append(n.get_rid())
	return out


func _kind(n: Node3D) -> String:
	return player.possessed_type if n == player else (str(n.get("prop_type")) if n.has_method("take_hit") else str(n.get_meta("prop_type")))


# [how many pairs lie more than DEEP in each other, how deep the worst two do]
func _piled(them: Array) -> Array:
	var n := 0
	var worst := 0.0
	for i in them.size():
		for j in i:
			if drawn(them[i]).origin.distance_to(drawn(them[j]).origin) > (PropLib.dims(_kind(them[i])).length() + PropLib.dims(_kind(them[j])).length()) * 0.5:
				continue
			var d := _in(them[i], them[j])
			worst = maxf(worst, d)
			n += int(d > DEEP)
	return [n, worst]


func _still(them: Array, most := 900) -> int:
	var last := them.map(func(n) -> Transform3D: return drawn(n))
	var quiet := 0
	for i in most:
		await physics_frame
		var now := them.map(func(n) -> Transform3D: return drawn(n))
		quiet = quiet + 1 if range(them.size()).all(func(j: int) -> bool: return (now[j] as Transform3D).is_equal_approx(last[j])) else 0
		last = now
		if quiet > 240:   # (the host works out one fall after another)
			return i - 240
	return most


func _lowest(n: Node3D) -> float:
	return n.global_position.y - Settle.offset_of(_kind(n), n.global_basis.orthonormalized())


# Rows of them as on Halo Works, and what is done to them: [where it comes from (index), the shove], a number of times.
func _rows() -> void:
	for c: Array in [["halo_locker", 0.82], ["restaurant/fridge_A", 0.0], ["crate", 0.0], ["furniture/cabinet_medium", 0.0], ["barrel", 0.0]]:
		var t: String = c[0]
		var size := PropLib.dims(t)
		var gap: float = c[1] if c[1] > 0.0 else size.x + 0.04
		for what: String in ["front", "side", "blast"]:
			await start({"size": 40, "pieces": []})
			var them := []
			for row in 2:
				for i in 4:
					them.append(real(t, Vector3(i * gap, 0.0, row * (size.z + 1.2)), PI * row))   # (two rows that look at each other)
			await frames(5)
			var m := PropLib.shove_mass(t)
			match what:
				"front":   # (each of the first row, toward the other; then the other, back)
					for i in 8:
						main.knock_prop(int(them[i].get_meta("prop_index")), Vector3(0.4, 0.6, 4.5 if i < 4 else -4.5) * m)
						await frames(50)
				"side":
					for i in [0, 7, 3]:
						main.knock_prop(int(them[i].get_meta("prop_index")), Vector3(4.5 if i in [0, 4] else -4.5, 0.6, 0.3) * m)
						await frames(70)
				"blast":
					for k in 3:
						main._blast_props(Vector3(gap * (k + 0.5), 0.3, size.z * 0.5 + 0.6), 5.0, 9.0)
						await frames(60)
			var took := await _still(them)
			var got := _piled(them)
			var low: float = them.map(_lowest).min()
			print("%-22s %-6s %d pairs in each other, %.0f cm at worst; lowest %.3f, still after %.1f s" % [t, what, got[0], got[1] * 100.0, low, took / 60.0])
			if not table:
				check(got[0] == 0, "%s, %s: none lies in another (%d pairs, %.0f cm at worst)" % [t, what, got[0], got[1] * 100.0])
				check(low > -0.03 and took < 890, "...nor in the floor, and they come to rest (%.3f, %.1f s)" % [low, took / 60.0])


# One goes over where another lies.
func _onto() -> void:
	for t: String in ["halo_locker", "restaurant/fridge_A", "lamp"]:
		for onto: String in ["prop", "bot"]:
			await start({"size": 40, "pieces": []})
			var size := PropLib.dims(t)
			var them := [real(t, Vector3(0, 0, -8)), bot(t, Vector3(0, 0, 0))]
			await hide_as(t, Vector3(0, 0, 8))
			them.append(player)
			var low := []
			for z: float in [-8.0, 0.0, 8.0]:
				low.append(real("crate", Vector3(0.1, 0, z + size.z * 0.5 + 0.75)) if onto == "prop" else bot("crate", Vector3(0.1, 0, z + size.z * 0.5 + 0.75)))
			await frames(5)
			var push := Vector3(0, 0, 3.0) * PropLib.shove_mass(t)
			var watching := watch.bind(them, 420)
			main.knock_prop(int(them[0].get_meta("prop_index")), push)
			main._shove_disguise(them[1], push)
			main._shove_disguise(them[2], push)
			var ways: Array = await watching.call()
			var deep := range(3).map(func(i: int) -> float: return _in(them[i], low[i]))
			print("%s onto a crate (%s): in it %s, ends %s" % [t, onto, deep.map(func(d): return "%.3f" % d), ways.map(func(w): return "%.2v" % (w[-1].origin - w[0].origin))])
			if table:
				continue
			check(deep.max() < DEEP, "a %s goes over onto %s: it lies on it or against it, not in it (%.0f cm at worst)" % [t, "a crate" if onto == "prop" else "somebody who looks like a crate", deep.max() * 100.0])
			for i in [1, 2]:
				var a := apart(ways[0], ways[i])
				var end: float = ((ways[0][-1].origin - ways[0][0].origin) as Vector3).distance_to(ways[i][-1].origin - ways[i][0].origin)
				check(end < 0.1, "...%s comes to lie as the real one does (%.0f mm off; on the way %.0f mm, %.2f rad)" % [["", "the bot", "the player"][i], end * 1000.0, maxf(a[0], a[1]) * 1000.0, a[2]])


# One slides along, and the corner of another is in its way, to one side of its middle.
func _past() -> void:
	for t: String in ["crate", "furniture/couch", "halo_locker"]:
		for other: String in ["prop", "bot"]:
			await start({"size": 40, "pieces": []})
			var size := PropLib.dims(t)
			var them := [real(t, Vector3(0, 0, -8)), bot(t, Vector3(0, 0, 0))]
			await hide_as(t, Vector3(0, 0, 8))
			them.append(player)
			var side := size.x * 0.5 + 0.2
			var posts := []
			for z: float in [-8.0, 0.0, 8.0]:
				posts.append(real("crate", Vector3(side, 0, z + size.z * 0.5 + 1.0)) if other == "prop" else bot("crate", Vector3(side, 0, z + size.z * 0.5 + 1.0)))
			await frames(5)
			var push := Vector3(0, 0, 5.0) * PropLib.shove_mass(t)
			if t == "halo_locker":   # (it lies on its back already)
				for n in them:
					main.knock_prop(int(n.get_meta("prop_index")), Vector3.ZERO) if n.is_in_group("prop") else null
			var watching := watch.bind(them, 240)
			main.knock_prop(int(them[0].get_meta("prop_index")), push)
			main._shove_disguise(them[1], push)
			main._shove_disguise(them[2], push)
			var ways: Array = await watching.call()
			var deep := range(3).map(func(i: int) -> float: return _in(them[i], posts[i]))
			print("%s past a crate's corner (%s): in it %s, ends %s" % [t, other, deep.map(func(d): return "%.3f" % d), ways.map(func(w): return "%.2v" % (w[-1].origin - w[0].origin))])
			if table:
				continue
			check(deep.max() < DEEP, "a %s slides into the corner of %s: not into it (%.0f cm at worst)" % [t, "a crate" if other == "prop" else "somebody who looks like a crate", deep.max() * 100.0])
			for i in [1, 2]:
				var end: float = ((ways[0][-1].origin - ways[0][0].origin) as Vector3).distance_to(ways[i][-1].origin - ways[i][0].origin)
				check(end < 0.12, "...%s ends where the real one does (%.0f mm off)" % [["", "the bot", "the player"][i], end * 1000.0])


# The lockers of Halo Works, where the picture was taken: every one shot from in front, then kicked along.
func _works() -> void:
	main.load_map(MapData.load_file("res://maps/halo_works.json"))
	main.role = "angel"
	main.start_practice()
	await frames(5)
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	player = main.player
	await frames(330)
	var them: Array = main.props.filter(func(p) -> bool: return is_instance_valid(p) and str(p.get_meta("prop_type")) == "halo_locker")
	var before := _piled(them)
	for turn in 2:
		for p: Node3D in them:
			var face := p.global_basis.orthonormalized().z if turn == 0 else Vector3(sin(p.global_position.x * 7.0), 0, cos(p.global_position.x * 7.0))
			face.y = 0.0
			main.knock_prop(int(p.get_meta("prop_index")), (face.normalized() * 4.0 + Vector3.UP * 0.6) * PropLib.shove_mass("halo_locker"))
			await frames(15)
	var took := await _still(them, 1500)
	var got := _piled(them)
	print("Halo Works, %d lockers: before %d pairs in each other, %.0f cm; after all were shot twice %d pairs, %.0f cm at worst (still after %.1f s)" % [them.size(), before[0], before[1] * 100.0, got[0], got[1] * 100.0, took / 60.0])
	if not table:
		check(got[0] == 0, "Halo Works: %d lockers shot over, none lies in another (%d pairs, %.0f cm at worst)" % [them.size(), got[0], got[1] * 100.0])
