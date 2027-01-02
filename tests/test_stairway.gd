# Stairway Under Repair, walked by the real player's body in practice: the slow way, the broken flights, the clouds and the vents, by an angel, a demon as
# themselves, and one disguised as something small and as something large, where that should work. No leap, no flying, no dash: only feet.
#   godot --headless --fixed-fps 60 -s res://tests/test_stairway.gd [-- --only=slow,broken,clouds,vents,falls --who=angel,demon,small,large] [--map=res://...]
# Its parts don't depend on each other: start several at once, each with a user folder of its own.
extends "res://tests/test_cloud_step.gd"

const WAYS := ["slow", "broken", "clouds", "vents", "falls"]
const WHO := {"angel": ["angel", ""], "demon": ["demon", ""], "small": ["demon", "dungeon/stool"], "large": ["demon", "med_workbench"]}
const SIDE := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
const CLOUD_R := 5.2
var who := PackedStringArray(WHO.keys())
var stones := {}   # from which landing: [where one stands on each]
var took := 0


func _run() -> void:
	for i in 5:
		await physics_frame
	Arrivals.off = true
	var only := PackedStringArray(WAYS)
	var path := "res://maps/stairway_under_repair.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--who="):
			who = a.trim_prefix("--who=").split(",")
		elif a.begins_with("--map="):
			path = a.trim_prefix("--map=")
	var m: Dictionary = MapData.load_file(path)
	for p: Dictionary in m["pieces"]:
		if p.get("kind", "") == "sr_flight" and p["pos"][1] > 0.0:
			var at := MapData.vec(p["pos"]) + Vector3.UP * 1.2
			var n := int((at.y - 2.5) / 10.0) * 4 + 1
			if not stones.has(n):
				stones[n] = []
			stones[n].append(at)
	main.load_map(m)
	await steps(5)
	for w: String in WAYS:
		if w in only:
			await call("_way_" + w)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func spot(n: int, along := 11.5, across := 11.5) -> Vector3:   # (on landing n)
	return Vector3(SIDE[n % 4].x * along, n * 2.5, SIDE[n % 4].y * across)


# The keys that take them that way (x, z): which way is forward depends on where they look.
func keys(p: CharacterBody3D, way: Vector2) -> Vector2:
	var v: Vector3 = p.move_basis().inverse() * Vector3(way.x, 0, way.y)
	return Vector2(v.x, v.z)


# Steers them there on foot: runs, and jumps where the floor ends or a step is too high. True once they stand there.
func go(p: CharacterBody3D, to: Vector3, near := 0.45, limit := 600) -> bool:
	var stuck := 0
	var best := INF
	for i in limit:
		var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
		var on := p.is_on_floor()
		if on and d.length() < near and absf(p.global_position.y - to.y) < 0.45:
			p.test_input = {"dir": Vector2.ZERO}
			return true
		if d.length() < best - 0.02:
			best = d.length()
			stuck = 0
		else:
			stuck += 1
		if p.global_position.y < to.y - 3.4 or stuck > 240:
			break
		p.rotation.y = 0.0
		var dir := d.normalized() if d.length() > 0.12 else Vector2.ZERO
		var speed := Vector2(p.velocity.x, p.velocity.z).length()
		var v := p.velocity.y
		var left := (v + sqrt(v * v + 40.0 * maxf(p.global_position.y - to.y, 0.0))) / 20.0   # (s till it is down there)
		if not on and speed * left > d.length() + 0.2:
			dir = -d.normalized()   # (enough way on already: brake)
		var say_in := {"dir": keys(p, dir), "run": false}
		if (on or p.velocity.y <= 0.0 and p.velocity.y > -2.5) and dir != Vector2.ZERO:   # (a small thing hops along: it may be just over the floor)
			var ahead := p.global_position + Vector3(dir.x, 0, dir.y) * (0.12 + speed * 0.05)
			var edge := main.get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ahead + Vector3.UP * 0.9, ahead + Vector3.DOWN * 0.6,
					1 | CloudStep.feels(p.role), [p.get_rid()])).is_empty()
			if edge or stuck > 20 and to.y > p.global_position.y + 0.3:
				say_in["jump"] = true
		say_in["jump_held"] = true
		p.test_input = say_in
		await physics_frame
		took += 1
	p.test_input = {"dir": Vector2.ZERO}
	return false


func _way_slow() -> void:
	for w: String in who:
		var p := await as_one(WHO[w][0], spot(0, 13.8, 13.8) + Vector3.UP * 0.1, WHO[w][1])
		took = 0
		var got := 0
		for n in 16:
			var dir: Vector2 = (SIDE[(n + 1) % 4] - SIDE[n % 4]) * 0.5
			var lane: Vector2 = (SIDE[n % 4] + SIDE[(n + 1) % 4]) * 0.5 * 14.6
			var ok := await go(p, Vector3(lane.x - dir.x * 7.5, n * 2.5, lane.y - dir.y * 7.5))
			ok = ok and await go(p, Vector3(lane.x + dir.x * 7.7, (n + 1) * 2.5, lane.y + dir.y * 7.7), 0.6, 1200)
			ok = ok and (n == 15 or await go(p, spot(n + 1, 13.9, 13.9)))
			if not ok:
				print("   (stopped after landing %d at %.2v, %s)" % [n, p.global_position, p.possessed_type])
				break
			got = n + 1
		check(got == 16, "%s walks the ramps to the top: landing %d of 16, %.0f s" % [w, got, took / 60.0])


func _way_broken() -> void:
	for w: String in who:
		for n: int in stones:
			var p := await as_one(WHO[w][0], spot(n, 8.0, 8.0) + Vector3.UP * 0.1, WHO[w][1])
			await steps(10)
			took = 0
			var all: Array = stones[n].duplicate()
			all.append(spot(n + 2, 7.7, 7.7))
			var got := 0
			for at: Vector3 in all:
				if not await go(p, at, 0.6, 400):
					print("   (fell at stone %d: %.2v)" % [got + 1, p.global_position])
					break
				got += 1
			check(got == all.size(), "%s crosses the broken flight from landing %d: %d of %d jumps, %.0f s" % [w, n, got, all.size(), took / 60.0])


func cloud(j: int) -> Vector3:
	var at := Vector2.from_angle(deg_to_rad(45.0 - 45.0 * j)) * CLOUD_R
	return Vector3(at.x, j * 1.25, at.y)


func _way_clouds() -> void:
	if not "angel" in who:
		return
	var p := await as_one("angel", Vector3(7.6, 0.1, 0.0))
	took = 0
	var got := 0
	for j in range(1, 34):
		if not await go(p, cloud(j) if j < 33 else spot(16, 7.8, 7.8), 0.6, 500):
			print("   (fell at cloud %d: %.2v)" % [j, p.global_position])
			break
		got = j
	check(got == 33, "an angel goes up by the clouds alone: %d of 33, %.0f s" % [got, took / 60.0])
	for j in range(4, 33, 4):   # (the rose ones: from the landing beside it and back)
		p = await as_one("angel", spot(j / 2, 8.0, 8.0) + Vector3.UP * 0.1)
		await steps(5)
		var on := await go(p, cloud(j), 0.7, 300)
		check(on and await go(p, spot(j / 2, 7.9, 7.9), 0.7, 300), "...from landing %d onto the rose cloud and back" % (j / 2))


func _way_vents() -> void:
	if not "demon" in who:
		return
	for n: int in [0, 5, 10]:
		for to: Vector2 in [Vector2(9.4, 11.5), Vector2(11.5, 9.4), Vector2(13.6, 13.6)]:
			var p := await as_one("demon", spot(n) + Vector3.UP * 0.3)
			var up := await rise(p, 45)
			var on := false
			for i in 150:
				var goal := spot(n + 4, to.x, to.y)
				var d := Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z)
				p.rotation.y = 0.0
				p.test_input = {"dir": keys(p, d.normalized()) if p.global_position.y > goal.y + 0.1 and d.length() > 0.2 else Vector2.ZERO}
				await physics_frame
				up = maxf(up, p.global_position.y)
				if p.is_on_floor() and absf(p.global_position.y - goal.y) < 0.1:
					on = true
					break
			check(on, "a demon is thrown from %d through the hatch of landing %d and lands beside it (%.1f m up, at %.2v)" % [n, n + 4, up - n * 2.5, p.global_position])


# Whoever misses a step lands at the foot of it, unhurt, and gets out of the lava by themselves.
func _way_falls() -> void:
	for w: String in who:
		var p := await as_one(WHO[w][0], Vector3(3.0, 1.0, 3.0), WHO[w][1])
		await steps(60)
		check(await go(p, Vector3(0.0, 0.0, 8.0), 0.8, 900), "%s walks out of the lava (%.2v)" % [w, p.global_position])
