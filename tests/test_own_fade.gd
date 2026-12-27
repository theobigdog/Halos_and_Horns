# Your own disguise goes faint while it fills your view (own_fade.gd): it starts and ends where it should, never flickers,
# is itself again however it ends, and nobody else can tell: what is sent, our box, our look's materials and nodes, the
# real props and everybody else's copies stay as they are.
#   godot --headless --fixed-fps 60 -s res://tests/test_own_fade.gd
extends SceneTree

const Player = preload("res://scripts/player.gd")
const Remote = preload("res://scripts/remote_player.gd")
const OwnFade = preload("res://scripts/own_fade.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var failures := 0
var world: Node3D
var walls := []
var p


func _initialize() -> void:
	world = Node3D.new()
	root.add_child(world)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func wall(at: Vector3, size: Vector3, stays := false) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	b.position = at
	world.add_child(b)
	if not stays:
		walls.append(b)


# As wide as the prop, with a wall at its back and a roof close over it: no room for the camera.
func closet(prop: String) -> void:
	open()
	var s := PropLib.make_shape(prop)
	var half := Vector2((s as BoxShape3D).size.x, (s as BoxShape3D).size.z) * 0.5 if s is BoxShape3D else Vector2.ONE * (s as CylinderShape3D).radius
	for side: float in [-1.0, 1.0]:
		wall(Vector3(side * (half.x + 0.16), 2, -0.5), Vector3(0.2, 4, 3))
	wall(Vector3(0, 2, half.y + 0.16), Vector3(half.x * 2 + 1, 4, 0.2))
	wall(Vector3(0, PropLib.height(prop) + 0.4, 0), Vector3(half.x * 2 + 1, 0.2, 4))


func open() -> void:
	for w in walls:
		w.free()
	walls.clear()


func become(prop: String, look: float) -> void:
	p.global_position = Vector3(0, 0.02, 0)
	p.velocity = Vector3.ZERO
	p.force_possess(prop)
	p.pivot.rotation = Vector3(look, 0, 0)


func _run() -> void:
	wall(Vector3(0, -0.5, 0), Vector3(80, 1, 80), true)
	p = Player.new()
	p.role = "demon"
	world.add_child(p)
	await frames(5)

	# in the open nothing ever fades, whatever it is and wherever we look
	var faded := []
	var most := 0.0
	for prop in PropLib.TYPES:
		if prop in PropLib.SMALL:
			continue
		p.possessed_type = prop
		p.shape_node.shape = PropLib.make_shape(prop)
		p.shape_node.position.y = PropLib.height(prop) * 0.5
		p.pivot.position.y = maxf(PropLib.height(prop), 0.6) + Player.CAMERA_ABOVE_HEAD
		p.camera.position = Vector3(0, 0, Player.THIRD_PERSON_DISTANCE)
		for look: float in [0.3, 0.0, -0.4, -0.8, Player.LOOK_DOWN]:
			p.pivot.rotation.x = look
			most = maxf(most, OwnFade.share(p.shape_node, p.camera))
			var f := OwnFade.new()
			for reach: float in [1.0, 0.95, OwnFade.FAR]:   # (that near its usual distance)
				f.step(1.0, p.visual_root, p.shape_node, p.camera, reach)
			if f.now > 0.0:
				faded.append(prop)
	check(faded.is_empty() and most > 0.05, "in the open nothing fades, whatever it is and wherever we look (the most one covers: %.2f of the view) %s" % [most, faded.slice(0, 5)])
	p.possessed_type = ""
	p._apply_form()

	# the share itself, against what can be worked out: a wall of a box straight ahead, one all round us, one behind us
	var cam := Camera3D.new()
	cam.fov = 90.0
	world.add_child(cam)
	cam.position = Vector3(0, 50, 0)
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	world.add_child(cs)
	var aspect := cam.get_viewport().get_visible_rect().size.aspect()
	cs.shape.size = Vector3(1, 1, 0.001)
	cs.position = Vector3(0, 50, -1)
	var flat := OwnFade.share(cs, cam)
	cs.shape.size = Vector3(1, 1, 1)
	cs.position = Vector3(0, 50, 0)
	var inside := OwnFade.share(cs, cam)
	cs.position = Vector3(0, 50, 2)
	check(absf(flat - 0.25 / aspect) < 0.002 and inside > 0.999 and OwnFade.share(cs, cam) == 0.0,
			"how much of the view a box covers: %.3f (a quarter of its height each way), %.2f inside it, none behind us" % [flat, inside])
	cs.free()
	cam.free()
	p.camera.current = true

	# in there it goes, smoothly, and comes back when the camera has room again
	for prop: String in ["crate", "barrel", "restaurant/fridge_A"]:
		closet(prop)
		become(prop, -0.7)
		var was := 0.0
		var step := 0.0
		var back := 0.0
		for i in 120:
			await physics_frame
			step = maxf(step, absf(p.own_fade.now - was))
			back = maxf(back, was - p.own_fade.now)
			was = p.own_fade.now
		var held: float = p.own_fade.now
		check(held > 0.5 and step < 0.07 and back == 0.0, "%s in a closet: faint (%.2f, covering %.2f of the view), never more than %.3f a step, and never back on the way" % [
				prop, held, OwnFade.share(p.shape_node, p.camera), step])
		open()
		var steps := 0
		step = 0.0
		var again := 0.0
		while p.own_fade.now > 0.0 and steps < 300:
			await physics_frame
			steps += 1
			step = maxf(step, was - p.own_fade.now)
			again = maxf(again, p.own_fade.now - was)
			was = p.own_fade.now
		check(p.own_fade.now == 0.0 and p.own_fade._shown == 0.0 and step < 0.05 and again == 0.0, "...and with room behind it, itself again after %.1f s, just as smoothly" % (steps / 60.0))

	# no flicker: a view that wobbles right where it starts, or half way, leaves it as it is
	var wob := OwnFade.new()
	var worst := 0.0
	for middle: float in [OwnFade.FROM, (OwnFade.FROM + OwnFade.FULL) * 0.5, OwnFade.FULL]:
		wob._goal = 0.0
		var seen := []
		for i in 240:
			var covers := middle + OwnFade.SLACK * 0.45 * (1.0 if i % 2 == 0 else -1.0)
			wob._goal = clampf(wob._goal, smoothstep(OwnFade.FROM, OwnFade.FULL, covers), smoothstep(OwnFade.FROM - OwnFade.SLACK, OwnFade.FULL - OwnFade.SLACK, covers))
			wob.now = move_toward(wob.now, wob._goal, (OwnFade.GO if wob._goal > wob.now else OwnFade.BACK) / 60.0)
			if i > 60:
				seen.append(wob.now)
		worst = maxf(worst, seen.max() - seen.min())
	check(worst == 0.0, "a view that wobbles right at the edge changes nothing (%.4f)" % worst)

	# however it ends, it is itself again; and nobody else's business
	closet("crate")
	become("crate", -0.7)
	await frames(90)
	var look: Node3D = p._prop_visual()
	var parts := look.find_children("*", "GeometryInstance3D", true, false)
	var real: Node3D = PropLib.make_visual("crate")
	world.add_child(real)
	var r = Remote.new()
	world.add_child(r)
	r.apply_state(Vector3(9, 0, 0), 0.0, "crate", "demon")
	await frames(10)
	var others := real.find_children("*", "GeometryInstance3D", true, false) + r.find_children("*", "GeometryInstance3D", true, false)
	var mine_same := parts.all(func(g): return g.transparency == 0.0 and g.cast_shadow == real.find_children("*", "GeometryInstance3D", true, false)[parts.find(g)].cast_shadow and g.visible)
	check(p.own_fade.now > 0.5 and not parts.is_empty() and mine_same, "faint for the renderer alone: our %d parts keep their own settings, shadow and all" % parts.size())
	check(others.size() >= parts.size() * 2 and others.all(func(g): return g.transparency == 0.0), "a real crate and somebody else's (%d parts) are as they always are" % others.size())
	var sent := func(): return [p.global_position, p.shown_yaw(), p.possessed_type, p.flying, p.sneaking, p.prop_pose(), p.ride_at]   # (net_game.gd: c_state)
	var faint: Array = sent.call()
	p.own_fade.step(10.0, null, p.shape_node, p.camera, 1.0)
	check(sent.call() == faint and p.own_fade.now == 0.0, "what the others are sent is the same, faint or not")
	await frames(90)
	check(p.own_fade.now > 0.5, "faint again after that")
	p.vanish_time = 0.3
	await frames(4)
	var ghost: float = p.own_fade._shown
	await frames(40)
	check(ghost == 0.0 and p.own_fade._shown > 0.3, "invisible we are a ghost, no fainter; after it as before")
	p.toggle_view()
	await frames(3)
	check(p.own_fade.now == 0.0 and p.own_fade._shown == 0.0, "nothing of it in first person, where we don't see ourselves")
	p.toggle_view()
	await frames(90)
	check(p.own_fade.now > 0.5, "and back in third person it goes again")
	p.set_role("angel")
	await frames(3)
	check(p.own_fade.now == 0.0 and p.own_fade._look == null, "nor as an angel")
	print("test_own_fade: %d failure(s)" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)
