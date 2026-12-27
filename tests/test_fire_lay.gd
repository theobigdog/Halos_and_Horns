# What a fire lies on (fire_lay.gd; Dec 26: "it sticks up like a sheet sometimes"). Liquid Fire and Hellfire on flat ground, a kinked roof, a
# wall's top, a corner, stairs, under a low floor and beside a wall: nothing of them hangs in the air, and what burns is what is seen.
#   godot --headless -s res://tests/test_fire_lay.gd
extends SceneTree

const Lay = preload("res://scripts/fire_lay.gd")
const LiquidFire = preload("res://scripts/liquid_fire.gd")
const Fire = preload("res://scripts/fire.gd")
const Models = preload("res://scripts/models.gd")
const Skills = preload("res://scripts/skills.gd")

var fails := 0
var world: Node3D


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func box(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	b.position = pos
	b.rotation_degrees = rot
	world.add_child(b)
	return b


func puddle_lay(at: Vector3, r := Skills.POUR_RADIUS) -> RefCounted:
	return Lay.of(world.get_world_3d(), at, r * LiquidFire.SPREAD, -0.5, Skills.POUR_REACH_UP, LiquidFire.FLAMES_UP, LiquidFire.CELLS)


func fire_lay(at: Vector3) -> RefCounted:
	return Lay.of(world.get_world_3d(), at, Skills.FIRE_RADIUS * Fire.LAY_OUT, -0.5, 1.5, Skills.FIRE_RADIUS * Fire.FLAMES_UP, Fire.LAY_CELLS)


# How far the worst spot of a surface is from real ground (straight down or up), and its size on the plan.
func off_ground(l: RefCounted) -> Array:
	var space := world.get_world_3d().direct_space_state
	var v: PackedVector3Array = l.mesh(world.get_world_3d()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var worst := 0.0
	var where := Vector3.ZERO
	var area := 0.0
	for i in range(0, v.size(), 3):
		var a := v[i]
		var b := v[i + 1]
		var c := v[i + 2]
		area += absf((b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)) * 0.5
		for w: Vector3 in [Vector3(0.96, 0.02, 0.02), Vector3(0.02, 0.96, 0.02), Vector3(0.02, 0.02, 0.96), Vector3(0.334, 0.333, 0.333), Vector3(0.5, 0.49, 0.01)]:
			var p: Vector3 = l.at + a * w.x + b * w.y + c * w.z
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.12, p + Vector3.DOWN * 3.0))
			var off := 3.0 if hit.is_empty() else absf(hit["position"].y - p.y)
			if off > worst:
				worst = off
				where = p
	return [worst, area, where]


func straight(a: Vector3, b: Vector3) -> bool:
	return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.3, b + Vector3.UP * 0.3)).is_empty()


func wall_near(p: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	q.shape = ball
	q.transform.origin = p + Vector3.UP * 0.6
	return not world.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _go() -> void:
	world = Node3D.new()
	root.add_child(world)
	box(Vector3(0, -0.5, 0), Vector3(400, 1, 400))

	# --- in the open: one plane, as ever
	await physics_frame
	await physics_frame
	var l := puddle_lay(Vector3(-100, 0, 0))
	check(l.found and l.plane and not l.bumpy() and l.rays < 60, "flat open ground: one plane, drawn as it always was (%d rays)" % l.rays)
	l = fire_lay(Vector3(-100, 0, 0))
	check(l.found and l.plane and not l.bumpy(), "...for Hellfire too")
	check(l.burns(Vector3(-99, 0, 0)) and l.burns(Vector3(-99, 1.2, 0)), "...and it burns as before")

	# --- a wall's top, half a meter wide and 3 m up
	box(Vector3(0, 1.5, 0), Vector3(0.5, 3, 12))
	await physics_frame
	await physics_frame
	l = puddle_lay(Vector3(0.1, 3, 0))
	var o := off_ground(l)
	check(not l.plane and l.holes and o[0] < 0.03, "a puddle on a wall's top lies on it all over (%.3f m off at worst)" % o[0])
	check(absf(o[1] - 0.5 * 2.0 * l.reach) < 0.03, "...from edge to edge and no further (%.2f m2)" % o[1])
	check(l.burns(Vector3(0.1, 3, 0.8)) and not l.burns(Vector3(0.1, 0, 0)), "...it burns up there, and nobody at the wall's foot")
	l = fire_lay(Vector3(0.1, 3, 0))
	var w: PackedFloat32Array = l.ways()
	check(absf(w[0] - 0.15) < 0.04 and absf(w[Lay.SIDES / 2] - 0.35) < 0.04 and w[Lay.SIDES / 4] > 2.0 and w[Lay.SIDES * 3 / 4] > 2.0,
			"Hellfire up there runs along the wall, not out over its sides (%.2f and %.2f m to the edges, %.2f along)" % [w[0], w[Lay.SIDES / 2], w[Lay.SIDES / 4]])

	# --- beside a wall: not through it
	var foot := puddle_lay(Vector3(0.7, 0, 0))
	o = off_ground(foot)
	check(foot.holes and o[0] < 0.03 and foot.burns(Vector3(1.2, 0, 0)) and not foot.burns(Vector3(-0.6, 0, 0)), "at a wall's foot it stops at the wall, and does not burn behind it")
	var v: PackedVector3Array = foot.mesh(world.get_world_3d()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var least := INF
	for p in v:
		least = minf(least, p.x)
	check(absf(least + 0.45) < 0.03, "...right up to it (%.2f m from the middle, the wall is at 0.45)" % -least)

	# --- a wall that ends beside the fire, and a doorway: what lies round the corner is neither seen in flames nor burning
	box(Vector3(-40.8, 1.5, -5.4), Vector3(0.2, 3, 12))          # (its end is at z 0.6)
	box(Vector3(-61.0, 1.5, -5.5), Vector3(0.1, 3, 10))          # (thinner than the grid is fine; a door 1 m wide, from z -0.5 to 0.5)
	box(Vector3(-61.0, 1.5, 5.5), Vector3(0.1, 3, 10))
	box(Vector3(-81.0, 1.5, 0.3), Vector3(0.12, 3, 0.12))        # (a post)
	await physics_frame
	await physics_frame
	for e: Array in [["a wall that ends beside it", Vector3(-41.7, 0, 0), true], ["a doorway", Vector3(-62.0, 0, 0.7), true], ["a post", Vector3(-81.7, 0, 0), false]]:
		for f: RefCounted in [fire_lay(e[1]), puddle_lay(e[1])]:
			var far: float = Skills.FIRE_RADIUS if f.reach > 2.0 else Skills.POUR_RADIUS
			var hurt := []
			var safe := []
			var seen := []
			for ix in range(-9, 10):
				for iz in range(-9, 10):
					var off := Vector2(ix, iz) / 9.0 * far
					if off.length() > far:
						continue
					var p: Vector3 = f.at + Vector3(off.x, 0, off.y)
					if wall_near(p, 0.33):
						continue   # (nobody can stand there)
					var open: bool = straight(f.at, p) or not e[2]
					if f.burns(p) != open and straight(f.at, p + (f.at - p).normalized().rotated(Vector3.UP, PI * 0.5) * 0.2) == straight(f.at, p + (f.at - p).normalized().rotated(Vector3.UP, -PI * 0.5) * 0.2):
						(safe if open else hurt).append(off.snapped(Vector2.ONE * 0.01))
					if (off.length() < f.way(off)) != open and straight(f.at, p + (f.at - p).normalized().rotated(Vector3.UP, PI * 0.5) * 0.2) == straight(f.at, p + (f.at - p).normalized().rotated(Vector3.UP, -PI * 0.5) * 0.2):
						seen.append(off.snapped(Vector2.ONE * 0.01))
			check(hurt.is_empty() and safe.is_empty(), "%s, %s: it burns where the straight way there is free (hurt behind it: %s, safe in the fire: %s)" % [
					"Hellfire" if f.reach > 2.0 else "a puddle", e[0], hurt.slice(0, 4), safe.slice(0, 4)])
			check(seen.is_empty(), "...and is drawn there and nowhere else (%s)" % [seen.slice(0, 4)])

	# --- a roof: 30 degrees, then 50 (the one in the picture), then the eaves
	var upper := box(Vector3(20, 0, 0), Vector3(3, 0.2, 8), Vector3(0, 0, -30))
	var fold := Vector3(20, 6, 0)
	upper.position = fold - upper.basis * Vector3(1.5, 0.1, 0)
	var lower := box(Vector3(20, 0, 0), Vector3(1.2, 0.2, 8), Vector3(0, 0, -50))
	lower.position = fold + lower.basis * Vector3(0.6, -0.1, 0)
	await physics_frame
	await physics_frame
	var on_upper: Vector3 = fold - upper.basis * Vector3(0.3, 0, 0)
	l = puddle_lay(on_upper)
	o = off_ground(l)
	check(not l.plane and o[0] < 0.05, "over the kink in a roof it folds (%.3f m off at worst, at %s)" % [o[0], o[2].snapped(Vector3.ONE * 0.01)])
	l = puddle_lay(fold + lower.basis * Vector3(1.0, 0, 0))
	o = off_ground(l)
	var out := -INF
	for p: Vector3 in l.mesh(world.get_world_3d()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		out = maxf(out, p.x + l.at.x)
	var eaves: float = (fold + lower.basis * Vector3(1.2, 0, 0)).x
	check(o[0] < 0.05 and absf(out - eaves) < 0.03, "...and stops at the eaves (%.2f m past them)" % (out - eaves))

	# --- the corner of a block
	box(Vector3(40, 1, 0), Vector3(4, 2, 4))
	await physics_frame
	await physics_frame
	l = puddle_lay(Vector3(41.7, 2, 1.7))
	o = off_ground(l)
	check(o[0] < 0.03, "on a corner it ends at both edges (%.3f m off at worst, %.2f m2)" % [o[0], o[1]])

	# --- stairs from the catalog, with the smooth ramp nobody sees
	var stairs := Models.make_structure("dungeon/stairs")
	stairs.position = Vector3(60, 0, 0)
	world.add_child(stairs)
	await physics_frame
	await physics_frame
	var up: Vector3 = Models.stair_step("dungeon/stairs")
	var size: Vector3 = Models.size("dungeon/stairs")
	var mid := main_ground(Vector3(60, size.y * 0.5 + 1.0, 0))
	l = puddle_lay(mid)
	var steps := {}
	for i in l._h.size():
		if not is_nan(l._h[i]):
			steps[snappedf(l._h[i], 0.02)] = true
	check(not l.plane and steps.size() >= 3 and steps.size() < 14, "on a stair it lies on the steps, not on the ramp over them (heights %s; up %s)" % [steps.keys(), up])
	var level := 0
	for i in l._n.size():
		if not is_nan(l._h[i]) and l._n[i].y > 0.99:
			level += 1
	check(level > steps.size() * 4, "...each bit of it level (%d spots)" % level)
	var fronts := 0.0
	v = l.mesh(world.get_world_3d()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, v.size(), 3):
		var n := (v[i + 1] - v[i]).cross(v[i + 2] - v[i])
		if absf(n.normalized().y) < 0.1:
			fronts += n.length() * 0.5
	check(fronts > 0.3, "...and over the fronts of the steps (%.2f m2)" % fronts)

	# --- under a low floor
	box(Vector3(80, 1.3, 0), Vector3(6, 0.2, 6))
	await physics_frame
	await physics_frame
	l = fire_lay(Vector3(80, 0, 0))
	check(l.found and l.bumpy() and absf(l.cap - 1.2) < 0.02, "under a low floor the flames are kept under it (%.2f m)" % l.cap)
	check(l.burns(Vector3(80, 0, 0)) and not l.burns(Vector3(80, 1.4, 0)), "...and nobody burns on top of that floor")
	l = fire_lay(Vector3(83.4, 0, 0))
	var t: Image = l.texture().get_image()
	check(not l.plane and t.get_pixel(2, 6).g < 1.3 and t.get_pixel(11, 6).g > 3.0, "...half under it: low there, as high as ever beside it")

	# --- on a loose crate: not the map's, so nothing is asked of the map (a crate and a demon dressed as one are the same to a fire)
	var crate := box(Vector3(100, 0.5, 0), Vector3(1, 1, 1))
	crate.add_to_group("prop")
	await physics_frame
	await physics_frame
	l = puddle_lay(Vector3(100, 1, 0))
	check(not l.found and l.burns(Vector3(100.4, 1, 0)), "on top of a loose crate: as it always was")
	l = puddle_lay(Vector3(99.2, 0, 0))
	check(l.plane, "...and beside one it is not cut")

	# --- the fires themselves
	var made := []
	for at: Vector3 in [Vector3(-100, 0, 0), Vector3(0.1, 3, 2), on_upper, mid, Vector3(80, 0, 0)]:
		var p := LiquidFire.new()
		p.life_time = 1.0
		p.position = at
		world.add_child(p)
		made.append(p)
		var f := Fire.new()
		f.from = at + Vector3.UP
		f.to = at
		f.flight_time = 0.05
		f.life_time = 1.0
		world.add_child(f)
		made.append(f)
	for i in 20:
		await process_frame
	check(made.all(func(n) -> bool: return is_instance_valid(n)), "both burn on all of them")
	# (Dec 26: the ball bent over a stair or an edge showed its own faces, sheets with straight sides. There it has none now)
	var bent := made.filter(func(n) -> bool: return n is Fire and n.lay != null and n.lay.bumpy())
	check(bent.size() >= 2 and bent.all(func(f) -> bool: return f._body != null and not f._dome.visible and not f._core.visible and not f._flash.visible),
			"Hellfire where the ground is not flat (%d of them) is no bent shell" % bent.size())
	check(made.any(func(n) -> bool: return n is Fire and n._body == null and n._dome.visible), "...and in the open the ball it always was")
	for spot: Vector3 in [mid, Vector3(0.1, 3, 2)]:
		var far: PackedFloat32Array = fire_lay(spot).ways()
		var notch := INF
		for k in far.size():
			notch = minf(notch, far[k] / minf(far[k - 1], far[(k + 1) % far.size()]))
		check(notch > 0.6, "it goes as far to every side as the ground does, without a notch (%.2f of what is beside it)" % notch)
	var t0 := Time.get_ticks_usec()
	Lay._kept.clear()
	l = puddle_lay(mid)
	l.mesh(world.get_world_3d())
	var t1 := Time.get_ticks_usec()
	var r0: int = l.rays
	l = fire_lay(mid)
	l.texture()
	l.sides()
	var t2 := Time.get_ticks_usec()
	print("      a puddle on a stair: %.1f ms, %d rays; Hellfire: %.1f ms, %d rays" % [(t1 - t0) / 1000.0, r0, (t2 - t1) / 1000.0, l.rays])
	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if fails > 0 else 0)


func main_ground(from: Vector3) -> Vector3:
	return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0))["position"]
