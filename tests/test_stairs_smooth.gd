# Running up and down stairs is one even glide on your own screen (Dec 26: "awful stuttering when I run up some stairs as a demon").
#   godot --headless --fixed-fps 144 -s res://tests/test_stairs_smooth.gd       (-- --role=demon --kind=garden_steps --log)
# A real player goes straight up a flight with the key held, walking and running. On every frame that is DRAWN it is noted where the view
# is, where our own body is, and how high the body stands in the view. Climbing, neither may ever go down again, no picture may
# leap, and the body may not bob up and down in the view.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")

var main: Node
var player: CharacterBody3D
var failures := 0
var probe: Probe


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	seed(20261226)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


# What is about to be drawn (its _process runs after everybody else's).
class Probe extends Node:
	var p: Node
	var on := false
	var seen := []    # [when, the camera, the body, how fast it falls or climbs]
	func _process(_delta: float) -> void:
		if on:
			seen.append([(Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction()) / float(Engine.physics_ticks_per_second),
					p.camera.global_position, p.visual_root.global_position])


func _run() -> void:
	for i in 5:
		await physics_frame
	var roles := ["demon", "angel"]
	var kinds := ["garden_steps", "cascade_stair"]
	var log := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			roles = [a.trim_prefix("--role=")]
		elif a.begins_with("--kind="):
			kinds = [a.trim_prefix("--kind=")]
		log = log or a == "--log"
	var pieces := []
	for i in kinds.size():
		pieces.append({"type": "building", "kind": kinds[i], "look": 0, "pos": [i * 20.0 - 10.0, 0.0, 0.0]})
	main.load_map(MapData.clean({"size": 70, "ceiling": 40, "random_props": 0, "pieces": pieces}))
	probe = Probe.new()
	probe.process_priority = 1000000
	root.add_child(probe)
	for role: String in roles:
		main.role = role
		main.start_practice()
		for i in 5:
			await physics_frame
		main.role = role
		main.start_round()
		await physics_frame
		if main.state == main.State.HIDING:
			main.time_left = 0.0
		for i in 5:
			await physics_frame
		main.time_left = 100000.0
		player = main.player
		player.frozen = false
		probe.p = player
		for i in kinds.size():
			for run: bool in [false, true]:
				await _flight(role, kinds[i], Vector3(i * 20.0 - 10.0, 0.0, 0.0), run, log)
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)


func _top(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 12.0, z), Vector3(x, -2.0, z), 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"].y if not hit.is_empty() else 0.0


# Up the flight (they climb toward -z), and down again.
func _flight(role: String, kind: String, at: Vector3, run: bool, log: bool) -> void:
	# how it climbs: where it begins and where its top is
	var x := at.x if kind != "cascade_stair" else at.x + 3.0
	var foot := INF
	var head := INF
	var high := 0.0
	for i in 121:
		var z := at.z + 6.0 - i * 0.1
		var y := _top(x, z)
		if foot == INF and y > 0.05:
			foot = z
		if y > high + 0.02:
			high = y
			head = z
	if log:
		var prof := ""
		for i in 121:
			prof += " %.2f" % _top(x, at.z + 6.0 - i * 0.1)
		print("  profile of %s: %s" % [kind, prof])
	if foot == INF or high < 0.5:
		check(false, "%s: no stairs found (%.2f high)" % [kind, high])
		return
	player.teleport_to(Vector3(x, 0.05, foot + 2.5))
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.pivot.rotation.y = 0.0
	player.test_input = {}
	for i in 40:
		await physics_frame
	probe.seen.clear()
	probe.on = true
	player.test_input = {"dir": Vector2(0, -1), "run": run}
	for i in 600:
		await physics_frame
		if player.global_position.z < head - 0.4 or player.global_position.y > high + 0.4:
			break
	probe.on = false
	player.test_input = {}
	var name := "%s, %s, %s" % [role, kind, "running" if run else "walking"]
	check(player.global_position.y > high - 0.1, "%s: got up it (%.2f of %.2f m)" % [name, player.global_position.y, high])
	_judge(name, foot, head, log)


func _judge(name: String, foot: float, head: float, log: bool) -> void:
	# only while on the stairs, a little in
	var s := probe.seen.filter(func(e: Array) -> bool: return (e[2] as Vector3).z < foot - 0.35 and (e[2] as Vector3).z > head + 0.25)
	if s.size() < 10:
		check(false, "%s: only %d pictures on the stairs" % [name, s.size()])
		return
	var back := [0.0, 0.0]      # the furthest the view, the body went down again in one go, cm
	var leap := [0.0, 0.0]      # the longest way in one picture against the usual, cm
	var falls := [0, 0]
	for w in 2:
		var ways := []
		var down := 0.0
		for i in range(1, s.size()):
			var d: Vector3 = s[i][w + 1] - s[i - 1][w + 1]
			var dt: float = s[i][0] - s[i - 1][0]
			ways.append(-d.z / maxf(dt, 0.0001))
			if d.y < -0.002:
				down -= d.y * 100.0
				back[w] = maxf(back[w], down)
				falls[w] += 1
			else:
				down = 0.0
		var usual := ways.duplicate()
		usual.sort()
		var mid: float = usual[usual.size() / 2]
		var frame: float = (s[-1][0] - s[0][0]) / (s.size() - 1)
		for v: float in ways:
			leap[w] = maxf(leap[w], absf(v - mid) * frame * 100.0)
	# how high the body stands in the view, off its own slow drift
	var bob := 0.0
	var rel := s.map(func(e: Array) -> float: return (e[2] as Vector3).y - (e[1] as Vector3).y)
	var lo := INF
	var hi := -INF
	for r: float in rel.slice(rel.size() / 3):
		lo = minf(lo, r)
		hi = maxf(hi, r)
	bob = (hi - lo) * 100.0
	if log:
		for i in s.size():
			print("  %.4f cam %.3f %.3f body %.3f %.3f rel %.3f" % [s[i][0], s[i][1].y, s[i][1].z, s[i][2].y, s[i][2].z, rel[i]])
	print("  %s: %d pictures; went down again: view %d times, %.1f cm at most, body %d times, %.1f cm; off its even way in one picture: view %.1f cm, body %.1f; the body bobs %.1f cm in the view"
			% [name, s.size(), falls[0], back[0], falls[1], back[1], leap[0], leap[1], bob])
	check(back[0] < 1.0 and back[1] < 1.0, "%s: going up, neither the view nor the body goes down again (%.1f and %.1f cm)" % [name, back[0], back[1]])
	check(leap[0] < 5.0 and leap[1] < 5.0, "%s: no picture leaps ahead (%.1f and %.1f cm off the usual)" % [name, leap[0], leap[1]])
	check(bob < 6.0, "%s: the body stays put in the view (%.1f cm up and down)" % [name, bob])
