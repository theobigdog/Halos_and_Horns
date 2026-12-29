# The big preview's view (scripts/wardrobe.gd, Preview): the wheel zooms on what is under the cursor and it stays there,
# back out to the whole body; dragging down looks from above, as far as straight down; the camera never gets inside the
# body nor looks at nothing; turning and changing pieces keep the view; Reset view.
#   godot --headless -s res://tests/test_wardrobe_view.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")
const SIZE := Vector2(480, 640)
const DT := 1.0 / 60.0

var failures := 0
var p: Wardrobe.Preview


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func outfit(head: String, crown := "") -> Array:
	var s = load(Characters.TALL[head])
	var o: Dictionary = Characters.default_outfit(s.ROLE)
	for slot in ["head", "upper", "lower"]:
		o[slot] = head
	o["crown"] = crown if crown != "" else (s.CROWN if s.CROWN != "" else o["crown"])
	return [s.ROLE, o]


func wear(e: Array) -> void:
	p.show_outfit(e[0], e[1])
	for i in 5:
		await process_frame
	p.model.process_mode = Node.PROCESS_MODE_DISABLED   # (standing still, to measure by)


# Moves the picture on by n frames; each one is given to `every`.
func frames(n: int, every := Callable()) -> void:
	for i in n:
		p._process(DT)
		if every.is_valid():
			every.call()


func wheel(notches: int, at: Vector2, every := Callable()) -> void:
	for i in absi(notches):
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_UP if notches > 0 else MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = true
		e.position = at
		p._on_input(e)
		frames(3, every)   # (the next notch comes while the picture is still on its way)
	frames(60, every)


func drag(by: Vector2, every := Callable()) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	p._on_input(b)
	for i in int(maxf(absf(by.x), absf(by.y))):
		var m := InputEventMouseMotion.new()
		m.relative = by / maxf(absf(by.x), absf(by.y))
		p._on_input(m)
		frames(1, every)
	var u: InputEventMouseButton = b.duplicate()
	u.pressed = false
	p._on_input(u)


func on_screen(q: Vector3) -> Vector2:
	return p._cam.unproject_position(p.model.global_transform * q)


func eye() -> Vector3:   # (the character's own space)
	return p.model.global_transform.affine_inverse() * p._cam.global_position


func at_home() -> bool:
	return p._aim_on.distance_to(p.HOME) < 0.002 and absf(p._yaw_on) < 0.002 and absf(p._pitch_on - p.TILT) < 0.002 and absf(p._dist_on - p._whole) < 0.003


# The points of one part of the character, as drawn (its own space): the highest, the lowest, the widest...
func furthest(way: Vector3) -> Vector3:
	var best: Vector3 = p._find_points()[0]
	for q in p._find_points():
		if q.dot(way) > best.dot(way):
			best = q
	return best


# Is anything of the character in the picture?
func in_picture() -> bool:
	var r := Rect2(Vector2.ZERO, SIZE)
	for q in p._find_points():
		if not p._cam.is_position_behind(p.model.global_transform * q) and r.has_point(on_screen(q)):
			return true
	return false


# The camera is out of the trunk: a column round the body up to the top of its head, hat or horns.
func outside() -> bool:
	var e := eye()
	return Vector2(e.x, e.z).length() > p.COLUMN or e.y > p._top or e.y < 0.0


func _run() -> void:
	p = Wardrobe.Preview.new()
	p.size = SIZE
	get_root().add_child(p)
	await process_frame
	var cam: Camera3D = p._cam
	await wear(outfit("TallKnightAmari"))
	var was := Vector3(0, 1.05, 0) + Vector3(0, sin(0.15), -cos(0.15)) * 4.1
	check(cam.position.distance_to(was) < 0.001 and cam.basis.is_equal_approx(Basis.looking_at(Vector3(0, 1.05, 0) - was)) and not p._reset.visible,
		"it opens on the whole body from the front, as before")

	# the wheel: what is under the cursor stays there, every frame of the way, and comes close
	for e in [outfit("TallKnightAmari"), outfit("Krampus"), outfit("DeepLure"), outfit("PegasusKnight")]:
		await wear(e)
		var head: String = e[1]["head"]
		var worst := [0.0, "", 0.0, 1.0e9]
		for part in [["the crown", Vector3.UP], ["a boot", Vector3(0.4, -1, -0.4)], ["the left wing or hand", Vector3.LEFT], ["the right one", Vector3.RIGHT], ["the front", Vector3(0, 0.2, -1)]]:
			p.reset_view()
			frames(90)
			var spot := furthest(part[1])
			var at := on_screen(spot)
			var far := cam.global_position.distance_to(spot)
			var track := func():
				var d := on_screen(spot).distance_to(at)
				if d > worst[0]:
					worst[0] = d
					worst[1] = part[0]
			wheel(14, at, track)
			worst[2] = maxf(worst[2], p._stands(p._aim_on, p._dist_on))
			worst[3] = minf(worst[3], far / cam.global_position.distance_to(spot))
			if not outside() or not in_picture():
				worst[0] = 1.0e9
				worst[1] = part[0] + ": camera inside the body, or nothing to see"
		check(worst[0] < 1.0, "%s: crown, boot, wings and front each stay under the cursor all the way in (at most %.2f px off, %s)" % [head, worst[0], worst[1]])
		check(worst[3] > 4.0 and worst[2] < 1.0, "%s: ...and come at least 4 times closer (%.1f times; the camera ends %.2f m or less away)" % [head, worst[3], worst[2]])

	# off the character altogether: its nearest part comes in instead, never bare air
	await wear(outfit("Krampus"))
	var bare := []
	for at in [Vector2(5, 5), Vector2(475, 5), Vector2(5, 635), Vector2(475, 635), Vector2(240, 2), Vector2(240, 638), Vector2(2, 320), Vector2(478, 320)]:
		p.reset_view()
		frames(90)
		wheel(20, at)
		var near := 1.0e9
		for q in p._find_points():
			near = minf(near, q.distance_to(p._aim_on))
		if not in_picture() or near > 0.25 or not outside():
			bare.append([at, near])
	check(bare.is_empty(), "with the cursor in a corner or at an edge, the nearest part of the character comes in, never bare air %s" % [bare])

	# as near and as far as it goes
	p.reset_view()
	frames(90)
	wheel(40, SIZE / 2)
	var nearest: float = p._stands(p._aim_on, p._dist_on)
	var still := cam.transform
	wheel(5, SIZE / 2)
	check(nearest >= p.NEAREST - 0.001 and nearest < 0.8 and outside() and cam.transform.is_equal_approx(still), "it stops %.2f m away, and more wheel changes nothing" % nearest)
	wheel(-40, Vector2(30, 30))
	check(absf(p._dist_on - p.FURTHEST) < 0.003 and p._aim_on.distance_to(p.HOME) < 0.002, "the other way it stops at %.1f m, on the whole body" % p._dist_on)
	p.reset_view()
	frames(90)
	var crown := on_screen(furthest(Vector3.UP))
	wheel(12, crown)
	var steps := [0.0]
	var last := [p._aim_on, p._dist_on]
	wheel(-12, Vector2(100, 600), func():
		steps[0] = maxf(steps[0], p._aim_on.distance_to(last[0]) + absf(p._dist_on - last[1]) * 0.1)
		if p._aim_on.distance_to(p.HOME) > last[0].distance_to(p.HOME) + 0.001:
			steps[0] = 1.0e9
		last[0] = p._aim_on   # (each by itself: a lambda has its own copy of the variable)
		last[1] = p._dist_on)
	check(at_home() and steps[0] < 0.1, "as many notches back out, with the cursor anywhere, is the whole body in the middle again, without a jump (%.3f m a frame at most)" % steps[0])

	# dragging down: from above, as far as straight down, the picture never flipping over
	p.reset_view()
	frames(90)
	var turn := [0.0, cam.basis]
	var watch := func():
		turn[0] = maxf(turn[0], cam.basis.get_rotation_quaternion().angle_to(turn[1].get_rotation_quaternion()))
		turn[1] = cam.basis
	drag(Vector2(0, 600), watch)
	check((-cam.basis.z).is_equal_approx(Vector3.DOWN) and turn[0] < 0.02 and cam.basis.y.is_equal_approx(Vector3.BACK) and in_picture(),
		"dragging down ends straight above it, looking straight down, its face toward the bottom of the picture; no flip on the way (%.3f rad a step at most)" % turn[0])
	var mid := on_screen(Vector3(0, 1.7, 0)).distance_to(SIZE / 2)
	drag(Vector2(400, 0), watch)
	check((-cam.basis.z).is_equal_approx(Vector3.DOWN) and mid < 1.0 and absf(p.model.rotation.y - 4.8) < 0.02 and turn[0] < 0.02, "...the head in the middle, and it still turns from there")
	var top := on_screen(furthest(Vector3.UP))
	var tip := furthest(Vector3.UP)
	wheel(20, top)
	check(on_screen(tip).distance_to(top) < 1.0 and outside() and eye().y > tip.y + 0.2, "...and zooms in on the crown from above, stopping over it (%.2f m)" % (eye().y - tip.y))
	drag(Vector2(0, -900), watch)
	check(absf(p._pitch_on - p.LOWEST) < 0.001 and turn[0] < 0.02, "dragging up goes back, to a little below level")

	# turning, zoomed in: what you zoomed in on stays in the middle, the camera goes round the body, not through it
	var through := []
	for part in [["crown", Vector3.UP], ["boot", Vector3(0.4, -1, -0.4)], ["wing", Vector3.LEFT], ["front", Vector3(0, 0.2, -1)]]:
		p.reset_view()
		frames(90)
		wheel(12, on_screen(furthest(part[1])))
		var aim: Vector3 = p._aim
		var hop := [0.0, cam.position]
		for down in [0, 60, 120, 200, 400, -800]:
			drag(Vector2(0, down))
			drag(Vector2(524, 0), func():
				if not outside() or on_screen(p._aim_on).distance_to(SIZE / 2) > 0.5 or p._aim != aim:
					through.append([part[0], down, eye()]))
	check(through.is_empty(), "turned all the way round at six heights, zoomed in on the crown, a boot, a wing and the front: it stays in the middle, the camera out of the body %s" % [through.slice(0, 3)])

	# another piece keeps the view; a body that isn't where we're looking comes to where we are
	p.reset_view()
	frames(90)
	drag(Vector2(40, 30))
	wheel(9, on_screen(furthest(Vector3.UP)))
	var view := cam.transform
	var before = p.model
	await wear(outfit("Krampus", "horns_goat"))
	check(p.model != before and cam.transform.is_equal_approx(view) and is_equal_approx(p.model.rotation.y, p._yaw_on) and p._yaw_on > 0.4, "other horns put on: the same view of them")
	p.reset_view()
	frames(90)
	wheel(16, on_screen(furthest(Vector3.LEFT)))
	var wide: float = p._aim_on.x
	await wear(outfit("TallSkeletonMinion"))
	frames(90)
	check(absf(wide) > 0.7 and in_picture() and p._dist_on < 1.0, "zoomed in on a wing tip %.2f m out, a body without wings: its nearest part instead of bare air" % absf(wide))

	# the look's picture, while the body is still being built, is the whole body from the front: not for a close view
	var pic := ImageTexture.create_from_image(Image.create_empty(64, 80, false, Image.FORMAT_RGBA8))
	var close_up: bool = p._picture(pic)
	p.reset_view()
	frames(90)
	check(not close_up and p._picture(pic), "a look's own picture only stands in for its body in the whole view")

	# Reset view
	drag(Vector2(700, 90))
	wheel(6, Vector2(200, 100))
	var shown: bool = p._reset.visible
	p._reset.pressed.emit()
	frames(1)
	var eased: bool = p._aim_on != p.HOME
	frames(90)
	check(shown and eased and at_home() and not p._reset.visible and not p.is_processing(), "Reset view is there once the view is changed, eases back to the whole body from the front, and goes")
	p.set_distance(3.5)   # (the shrine's)
	wheel(8, Vector2(240, 100))
	p.reset_view()
	frames(90)
	check(absf(p._dist_on - 3.5) < 0.003 and at_home() and not p._reset.visible, "...at the shrine to its own distance")
	p.queue_free()

	# the lobby's figures: room around their place for wings that stretch, and as large as without it
	var lobby = load("res://scripts/menu_lobby.gd")
	var place := Control.new()
	get_root().add_child(place)
	for e in [["angel", "Rowan"], ["angel", "Veiled Warden"], ["angel", "Pegasus Maiden"], ["demon", "Prismatic Fiend"], ["demon", "The Oddest Cadet"]]:
		p = Wardrobe.Preview.new()
		p.set_distance(3.45)   # (menu_lobby.gd _stand_in)
		place.size = Vector2(412, 470)
		place.add_child(p)
		p.size = place.size
		await wear(outfit("TallKnightAmari"))
		var plain: float = on_screen(Vector3(0, 1.7, 0)).distance_to(on_screen(Vector3.ZERO)) / place.size.y
		p.lie_on(place, lobby.WINGS)
		var set_: Array = Characters.matching_sets(e[0]).filter(func(s): return s[0] == e[1])[0]
		p.show_outfit(e[0], set_[1])
		for i in 5:
			await process_frame
		var wings = p.model.get("_wm")
		wings._event = "stretch"
		wings._event_t = 0.0
		wings._event_len = 2.4
		wings._event_side = 0
		wings._event_in = 1000.0
		var reach := Rect2(on_screen(Vector3(0, 1, 0)), Vector2.ZERO)
		var end := Time.get_ticks_msec() + 2600
		while Time.get_ticks_msec() < end:
			await process_frame
			p._points_of = 0
			for q in p._find_points():
				reach = reach.expand(on_screen(q))
		check(Rect2(Vector2.ZERO, p.size).encloses(reach) and not Rect2(-p.position, place.size).encloses(reach), "the lobby's %s stretches past its place (%s), and nothing of it is cut off (%s in %s)" % [e[1], place.size, Rect2i(reach), p.size])
		for small in [Vector2(275, 313), Vector2(412, 470)]:
			place.size = small
			await process_frame
			var tall: float = on_screen(Vector3(0, 1.7, 0)).distance_to(on_screen(Vector3.ZERO)) / small.y
			check(absf(tall - plain) < 0.005 and (p.position + p.size * 0.5).distance_to(small * 0.5) < 1.0 and not p._has_point(-p.position - Vector2(3, 3)) and p._has_point(-p.position + Vector2(3, 3)) and not p._has_point(small - p.position + Vector2(3, 3)),
					"...in %s: as large as without the room (%.3f of the place's height, %.3f), in its middle, and only the place takes the mouse" % [small, tall, plain])
		p.queue_free()
	place.queue_free()
	await process_frame

	# the real thing: the Wardrobe open, the mouse over its preview
	var w = Wardrobe.new()
	get_root().size = Vector2i(1600, 900)
	get_root().add_child(w)
	w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}, [])
	for i in 6:
		await process_frame
	p = w.figure
	var r: Rect2 = p.get_global_rect()
	check(not w.find_children("*", "Label", true, false).any(func(l): return "Drag" in l.text), "no line of help under the preview (Dec 26)")
	var side: Control = w._side
	check(absf(side.size.x - side.custom_minimum_size.x) < 1.0, "nothing in the preview's column makes it wider than it is meant to be (%d of %d)" % [side.size.x, side.custom_minimum_size.x])
	for on_button in [false, true]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_UP
		e.pressed = true
		e.position = p._reset.get_global_rect().get_center() if on_button else r.position + r.size * Vector2(0.5, 0.2)
		e.global_position = e.position
		var d: float = p._dist
		get_root().push_input(e, true)
		check(p._dist < d - 0.1, "the wheel over the %s zooms" % ("Reset view button" if on_button else "preview"))
		for i in 3:
			await process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p._reset.get_global_rect().get_center()
		e.global_position = e.position
		get_root().push_input(e, true)
	check(p._aim == p.HOME and not p._dragging, "a click on Reset view resets, and doesn't start a drag")
	w.queue_free()
	await process_frame
	print("\n%s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)
