# The Horn Mill's solids, weight and sound (horn_mill.gd). What its lever does is in test_power.gd. Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_horn_mill.gd        (-- --only=still, person or lantern: a part of it; --table: every place something comes to rest)
# Over its railing is a steep roof nobody sees, so that nobody ends up under the bell or among the heads: here people and small props are let
# fall on it everywhere, and nobody may stay up there or be held anywhere on it.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const HM = preload("res://scripts/horn_mill.gd")
const ORG := Vector3(300, 0, 300)   # (a floor of its own, well off the map)

var main: Node
var player: CharacterBody3D
var mill: Node3D
var failures := 0


func _initialize() -> void:
	seed(20261230)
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


func _run() -> void:
	await frames(5)
	main.start_practice()
	main.role = "demon"
	main.start_round()
	main.rescue_off = true
	player = main.player
	await frames(5)
	var floor_ := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	fs.shape = BoxShape3D.new()
	(fs.shape as BoxShape3D).size = Vector3(80, 1, 80)
	floor_.add_child(fs)
	main.world_root.add_child(floor_)
	floor_.global_position = ORG - Vector3(0, 0.5, 0)
	mill = HB.make("hw_mill")
	main.world_root.add_child(mill)
	mill.global_position = ORG
	await frames(3)

	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	if only in ["", "still"]:
		_weight()
		_waits()
		_sound()
		_crawl()
		_rests()
	if only in ["", "person"]:
		await _falls("somebody", "")
	if only in ["", "lantern"]:
		await _falls("a standing lantern", "halloween/lantern_standing")

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# Whichever six pairs stand on it, it stays within what a structure may have (test_models.gd counts the six it starts with).
func _weight() -> void:
	var tris := func(m: Mesh) -> int:
		var sum := 0
		for s in m.get_surface_count():
			var i: int = m.surface_get_array_index_len(s)
			sum += (i if i > 0 else m.surface_get_array_len(s)) / 3
		return sum
	var own := 0
	for mi: MeshInstance3D in mill.find_children("*", "MeshInstance3D", true, false):
		if not str(mi.get_parent().name).begins_with("Horns"):
			own += tris.call(mi.mesh)
	var pairs := []
	for k: String in HM.Horns.KINDS:
		pairs.append(HM.Horns.parts(k).reduce(func(sum: int, e: Array) -> int: return sum + tris.call(e[1]), 0))
	var most := 0
	for s in pairs.size():
		var sum := own
		for i in HM.STANDS:
			sum += pairs[(s + i) % pairs.size()]
		most = maxi(most, sum)
	check(most < 40000 and pairs.min() > 400, "its heaviest six pairs on it, it has %d triangles" % most)


# The first mill of a game while the body builder is in the middle of a body and asks the renderer something, which only the main thread
# answers: it waits its turn, and they don't wait for each other for good. (If they do, this suite never ends.)
func _waits() -> void:
	var lock: Mutex = load("res://scripts/characters.gd").build_lock
	var said := []
	var builder := Thread.new()
	builder.start(func() -> void:
		lock.lock()
		said.append("at it")
		OS.delay_msec(150)
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nuniform float asked = 1.0;\nvoid fragment() { ALBEDO = vec3(asked); }"
		said.append(sh.get_shader_uniform_list().size())
		lock.unlock())
	while said.is_empty():
		OS.delay_msec(1)
	HM.Horns.forget()
	var got: int = HM.Horns.parts("kudu").size()
	var after := said.duplicate()
	builder.wait_to_finish()
	check(got > 0 and after == ["at it", 1], "made while the body builder is at work, its horns wait for that, and both get done")


func _sound() -> void:
	var s: AudioStream = load("res://scripts/sfx.gd").file("horn_mill")
	check(s != null and absf(s.get_length() - HM.LONG) < 0.05, "its sound is as long as a stroke (%.2f s)" % (s.get_length() if s != null else 0.0))


# A demon-sized box goes through the base from side to side, and out in front.
func _crawl() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.8, 0.5)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	var blocked := []
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK]:
		for i in 33:
			q.transform = Transform3D(Basis(), ORG + way * i * 0.1 + Vector3(0, 0.42, 0))
			if not root.world_3d.direct_space_state.intersect_shape(q, 1).is_empty():
				blocked.append(way * i * 0.1)
	check(blocked.is_empty(), "its crawl is open from end to end %s" % [blocked.slice(0, 4)])


# Every place where something small comes to rest on it: never on what isn't drawn.
func _rests() -> void:
	var small := CylinderShape3D.new()
	small.radius = 0.16
	small.height = 0.6
	var space := root.world_3d.direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = small
	q.collision_mask = 1
	q.margin = 0.0
	var air := []
	var seen := {}
	for i in 45:
		for j in 45:
			var from := ORG + Vector3(-3.3 + i * 0.15, 11.0, -3.3 + j * 0.15)
			q.transform = Transform3D(Basis(), from)
			q.motion = Vector3.DOWN * 10.9
			var r := space.cast_motion(q)
			if r[1] >= 1.0:
				continue
			q.transform.origin = from + q.motion * r[1]
			var on := space.get_rest_info(q)
			if on.is_empty() or (on["normal"] as Vector3).y < cos(player.floor_max_angle):
				continue
			var body := instance_from_id(on["collider_id"]) as Node
			var at: Vector3 = (on["point"] as Vector3) - ORG
			var what := "%s %.1f" % [body.name, at.y]
			seen[what] = seen.get(what, 0) + 1
			if body.name == "Glass" and at.y > HM.RAIL + 0.1:
				air.append(at.snappedf(0.01))
	if "--table" in OS.get_cmdline_user_args():
		print("TABLE ", seen)
	check(seen.size() > 0 and air.is_empty(), "nothing comes to rest on the roof over its railing %s" % [air.slice(0, 5)])


# Somebody lets themselves fall on it: from above on all of it, and pressing against it from all sides. A second or two later they are on the
# ground, or standing on something, and get away from there.
func _falls(who: String, form: String) -> void:
	_role(form)
	var hung := []
	var held := []
	var up := 0
	var tried := 0
	for r: float in [1.0, 1.6, 2.2, 2.7]:
		for i in 8:
			var a := TAU * (i + 0.25 * (int(r * 5.0) % 4)) / 8.0
			var y := 9.6
			var ray := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ORG + Vector3(sin(a) * r, 8.0, cos(a) * r), ORG + Vector3(sin(a) * r, 0.1, cos(a) * r), 1))
			for start: float in ([9.6] if i % 2 == 0 else [4.45 if r < 1.9 else 3.6]):      # (from over everything, or in under the boiler)
				y = start
				if y < 9.0 and (ray.is_empty() or ray["position"].y > y - 0.1):
					y = 9.6
				tried += 1
				player.test_input = {}
				await _put(ORG + Vector3(sin(a) * r, y, cos(a) * r))
				for f in 40:      # (until it has come to rest: a lantern tumbles down the side for a while)
					await frames(8)
					if f > 7 and player.is_on_floor() and player.velocity.length() < 0.3:
						break
				var at := player.global_position - ORG
				if not player.is_on_floor():
					# (between two of its parts, say: does it get out by walking?)
					hung.append("from %s at %s" % [Vector3(sin(a) * r, y, cos(a) * r).snappedf(0.1), at.snappedf(0.1)])
				if at.y > 0.2:
					up += 1
					var inside := Vector2(at.x, at.z).length() < HM.RAIL_AT and at.y < 4.2 and at.y > HM.TOP + 0.05
					var ways := 0
					for dir in 4:
						await _put(ORG + at)
						for f in 40:
							player.frozen = false
							player.pivot.rotation.y = wrapf(TAU * dir / 4.0 - player.rotation.y, -PI, PI)
							player.test_input = {"dir": Vector2(0, -1)}
							await frames(1)
						if (player.global_position - ORG - at).length() > 0.6:
							ways += 1
					if ways < 2 or inside:
						held.append("%s%s: %d of 4 ways" % [at.snappedf(0.1), " INSIDE" if inside else "", ways])
	check(hung.is_empty(), "%s falls on it from everywhere and is held nowhere (%d tries, %d stay up on it): %s" % [who, tried, up, ", ".join(hung.slice(0, 6))])
	check(held.is_empty(), "...and gets away from wherever it lands: %s" % ", ".join(held.slice(0, 6)))
	# running at the railing, and jumping: nobody gets over it
	var over := []
	for i in 6:
		var a := TAU * i / 6.0 + 0.2
		await _put(ORG + Vector3(sin(a), 0, cos(a)) * 4.4 + Vector3(0, 0.05, 0))
		var most := 0.0
		for f in 100:
			player.frozen = false
			player.pivot.rotation.y = wrapf(a - player.rotation.y, -PI, PI)
			player.test_input = {"dir": Vector2(0, -1), "jump": f % 25 == 0}
			await frames(1)
			var p := player.global_position - ORG
			if Vector2(p.x, p.z).length() < HM.RAIL_AT - 0.35:
				most = maxf(most, p.y)
		if most > 0.05 and most < 4.3:
			over.append("%.0f degrees, %.1f m up" % [rad_to_deg(a), most])
	check(over.is_empty(), "...nor climbs in over the railing: %s" % ", ".join(over))
	player.test_input = {}


func _role(form: String) -> void:
	if player.possessed_type != "":
		player.unpossess()
	player.frozen = false
	if form != "":
		player.global_position = ORG + Vector3(0, 30, 0)
		player.force_possess(form)


func _put(at: Vector3) -> void:
	player.test_input = {}
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.frozen = false
	await frames(2)
