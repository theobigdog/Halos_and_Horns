# Holding Shift as a prop turns its front to you (Ted, Dec 20; player._face_home, PropLib.front). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_home_facing.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const ORG := Vector3(300, 0, 300)
const GRAVE := "halloween/gravestone"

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


func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = size
	body.add_child(cs)
	main.world_root.add_child(body)
	body.global_position = at
	return body


# Which way its front looks, as everyone sees it (flat, world).
func _front() -> Vector3:
	var f = PropLib.front(player.possessed_type)
	return Basis(Vector3.UP, player.shown_yaw() + float(f if f != null else 0.0)) * Vector3.BACK


# How far (degrees) its front is off facing back along `going`.
func _off(going: Vector3) -> float:
	return rad_to_deg(_front().angle_to(-going.normalized()))


func _be(t: String, yaw: float) -> void:
	player.test_input = {}
	if player.possessed_type != "":
		player.unpossess()
	player.global_position = ORG + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.force_possess(t)
	player.rotation.y = 0.0
	player.pivot.rotation.y = 0.0
	player.visual_root.rotation.y = yaw
	await frames(10)


# Hold these keys for n frames; the biggest single-step turn (radians).
func _hold(dir: Vector2, shift: bool, n: int) -> float:
	var most := 0.0
	for i in n:
		var was: float = player.shown_yaw()
		player.test_input = {"dir": dir, "run": shift}
		await frames(1)
		most = maxf(most, absf(wrapf(player.shown_yaw() - was, -PI, PI)))
	return most


# E, and how far (degrees, flat) the spine's way is off the way you look, seen from the cactus, over its whole flight.
func _shot_off(dir: Vector2, shift: bool) -> float:
	player._anim_cd = 0.0
	player.test_input = {"dir": dir, "run": shift}
	if not player.try_animate():
		return 999.0
	var dart := player.visual_root.get_child(player.visual_root.get_child_count() - 1).find_child("Dart*", true, false) as Node3D
	var first := Vector3.INF
	var last := Vector3.INF
	for i in 60:
		await frames(1)
		await process_frame
		var at: Vector3 = dart.global_position - player.global_position
		if first == Vector3.INF:
			if dart.global_transform.basis.y.normalized().y < 0.2:   # (it lies level: it is on its way)
				first = at
				last = at
		elif dart.visible and Vector2(at.x - first.x, at.z - first.z).length() > Vector2(last.x - first.x, last.z - first.z).length():
			last = at
		if not dart.visible:
			break
	if first == Vector3.INF or last.distance_to(first) < 3.0:
		return 999.0
	var view: Vector3 = Basis(Vector3.UP, player.rotation.y + player.pivot.rotation.y) * Vector3.FORWARD
	return rad_to_deg(Vector2(last.x - first.x, last.z - first.z).angle_to(Vector2(view.x, view.z)))


# The Pokey Cactus shoots out of its front, so it faces away from you (Ted, Dec 24; PropLib.AIMED).
func _aimed() -> void:
	const C := "pokey_cactus"
	for body: Array in [[0.0, 0.0], [0.9, 1.1], [-2.0, -2.6]]:
		player.test_input = {}
		player.unpossess()
		player.global_position = ORG + Vector3(0, 0.05, 0)
		player.rotation.y = body[0]
		player.pivot.rotation.y = body[1]
		player.force_possess(C)
		await frames(3)
		var off: float = absf(await _shot_off(Vector2.ZERO, false))
		check(off < 3.0, "a cactus you copy shoots where you look, standing (%.1f degrees off)" % off)
		await frames(70)
	for w: Array in [[Vector2(0, -1), "forward"], [Vector2(-1, 0), "left"], [Vector2(1, 0), "right"], [Vector2(0.7, 0.7), "back at a slant"]]:
		await _be(C, 2.0)
		player.pivot.rotation.y = 0.8
		await _hold(w[0], true, 50)
		var off: float = absf(await _shot_off(w[0], true))
		check(off < 3.0 and player.velocity.length() > 2.0, "...running %s with Shift too (%.1f degrees off)" % [w[1], off])
		await frames(70)
	await _be(C, 2.0)
	await _hold(Vector2.ZERO, true, 60)
	player.rotate_y(0.7)   # (what look() does with Shift held)
	var off: float = absf(await _shot_off(Vector2.ZERO, true))
	check(off < 3.0, "...and standing with Shift, turned with the mouse (%.1f degrees off)" % off)
	await frames(70)
	# as every prop: without Shift it stays at the angle it has while you look round, and one taken over stays as it stood
	var was: float = player.shown_yaw()
	player.pivot.rotation.y += 1.0
	await _hold(Vector2(0, -1), false, 30)
	check(absf(wrapf(player.shown_yaw() - was, -PI, PI)) < 0.001, "...without Shift it keeps its angle while you look round")
	player.test_input = {}
	player.become_possessed(C, ORG + Vector3(0, 0.05, 0), 1.3, -1)
	await frames(20)
	check(absf(wrapf(player.shown_yaw() - 1.3, -PI, PI)) < 0.001, "a real cactus you take over stays as it stood")
	var plain := PropLib.make_visual(C)
	check(plain.transform.is_equal_approx(Transform3D.IDENTITY), "...and the real ones on a map are not turned")
	plain.free()
	player.unpossess()
	player.rotation.y = 0.3
	player.pivot.rotation.y = 1.0
	player.force_possess(GRAVE)
	check(is_zero_approx(player.visual_root.rotation.y), "any other prop you copy still starts out square to you")


# What has a face, or drives, goes nose first (Ted, Jan 1: "the Rubber ducky little devil face 180 degrees in the wrong direction").
# Where each nose is, from +z, as seen on the sheet (tools/prop_fronts.gd --raw); one of each kind is run about, the rest are asked.
const NOSES := {
	"pool_ducky_devil": 0, "pteranodon_jessique": 0, "sandbox_dump_truck": 0, "halloween/skull": 0, "sport_bicycle": 90, "sport_tricycle": 90, "med_handcart": -90,
	"pool_ducky_yellow": 0, "pool_ducky_angel": 0, "pool_float_yellow": 0, "pool_float_pink": 0, "sarge_penguin": 0, "plush_raccoon": 0, "carnival_teddy": 0,
	"pteranodon_father_sky": 0, "cakie": 0, "evil_pot_watchers": 0, "evil_pot_gnasher": 0, "snowman": 0, "snowman_angel": 0, "snowman_demon": 0,
	"med_scarecrow": 0, "med_dummy": 0, "cutout_angel_medieval": 0, "cutout_angel_modern": 0, "cutout_demon_medieval": 0, "cutout_demon_modern": 0,
	"jack_o_lantern_grin": 0, "jack_o_lantern_scary": 0, "jack_o_lantern_goofy": 0, "halloween/pumpkin_orange_jackolantern": 0,
	"halloween/pumpkin_yellow_jackolantern": 0, "halloween/skull_candle": 0, "sandbox_excavator": 0, "toy_train": 0, "winter_sled": 0,
	"house_vacuum": 0, "sport_ball_machine": 0, "rowboat_red": 0, "rowboat_teal": 0, "rowboat_wood": 0, "rowboat_charred": 0,
}
const RUN_ABOUT := 7


# How far (degrees) the nose of a thing turned by `yaw` is off `going`.
func _nose_off(t: String, yaw: float, going: Vector3) -> float:
	return rad_to_deg((Basis(Vector3.UP, yaw + deg_to_rad(float(NOSES[t]))) * Vector3.BACK).angle_to((going * Vector3(1, 0, 1)).normalized()))


func _noses() -> void:
	for t: String in NOSES.keys().slice(0, RUN_ABOUT):
		var worst := 0.0
		for w: Vector2 in [Vector2(0, -1), Vector2(-1, 0), Vector2(0.7, 0.7)]:
			await _be(t, 2.0)
			await _hold(w, true, 70)
			worst = maxf(worst, _nose_off(t, player.shown_yaw(), player.velocity))
		check(worst < 5.0, "%s goes nose first, straight on, sideways and back at a slant (%.0f degrees off at worst)" % [t, worst])
		await _be(t, 2.0)
		player.pivot.rotation.y = 0.8
		await _hold(Vector2.ZERO, true, 90)
		var view: Vector3 = Basis(Vector3.UP, player.rotation.y + player.pivot.rotation.y) * Vector3.FORWARD
		var off := _nose_off(t, player.shown_yaw(), view)
		player.test_input = {}
		player.unpossess()
		player.pivot.rotation.y = -1.1
		player.force_possess(t)
		view = Basis(Vector3.UP, player.rotation.y + player.pivot.rotation.y) * Vector3.FORWARD
		var copied := _nose_off(t, player.shown_yaw(), view)
		check(off < 3.0 and copied < 3.0, "...and standing it looks where you look, with Shift and as you copy one (%.0f, %.0f degrees off)" % [off, copied])
		player.become_possessed(t, ORG + Vector3(0, 0.05, 0), 1.3, -1)
		await frames(20)
		var real := PropLib.make_visual(t)
		check(absf(wrapf(player.shown_yaw() - 1.3, -PI, PI)) < 0.001 and real.transform.is_equal_approx(Transform3D.IDENTITY), "...one you take over stays as it stood, and no real one is turned")
		real.free()
	var wrong := []
	for t: String in NOSES:
		if PropLib.front(t) == null or absf(wrapf(float(PropLib.front(t)) - deg_to_rad(float(NOSES[t])) - PI, -PI, PI)) > 0.01:
			wrong.append(t)
	check(wrong.is_empty(), "everything with a face, and everything that drives, goes nose first (%d; not: %s)" % [NOSES.size(), ", ".join(wrong)])
	# a decoy of one runs as its owner does; any other as before
	var off_by := []
	for t: String in ["pool_ducky_devil", "sport_bicycle", "pokey_cactus", GRAVE, ""]:
		var m: Node = load("res://scripts/minion.gd").new()
		m.form = t
		main.world_root.add_child(m)
		m.global_position = ORG + Vector3(6, 0.05, 0)
		m.walk_to(ORG + Vector3(18, 0.05, 9))
		var off := 999.0
		for i in 50:
			await frames(1)
			if Vector2(m.velocity.x, m.velocity.z).length() > 1.0:
				var ahead: Vector3 = Basis(Vector3.UP, m.shown_yaw() + deg_to_rad({"sport_bicycle": 90.0, GRAVE: 180.0, "": 180.0}.get(t, 0.0))) * Vector3.BACK
				off = rad_to_deg(ahead.angle_to((m.velocity * Vector3(1, 0, 1)).normalized()))
		off_by.append("%s %.0f" % [t, off])
		if off > 6.0:
			off_by.append("WRONG")
		m.queue_free()
	check(not off_by.has("WRONG"), "a decoy of one runs nose first too, and one of a gravestone with its back first, as ever (%s)" % ", ".join(off_by))


# Standing (or lying) right against a wall, in a corner, or in among props, Shift and Ctrl turn it home all the same (Dec 25:
# "Bakery Mixer does not auto-adjust when I press Shift"): it steps a few cm aside for its corners, or goes the other way round.
# At every step its box is clear of everything, and nothing jumps.
func _against(t: String, key: String, yaw: float, how: String) -> void:
	await _be(t, yaw)
	var b := Basis(Vector3.UP, yaw)
	var half := Vector2(absf(b.x.x) * PropLib.dims(t).x + absf(b.z.x) * PropLib.dims(t).z, absf(b.x.z) * PropLib.dims(t).x + absf(b.z.z) * PropLib.dims(t).z) * 0.5
	var put := []
	match how:
		"wall":
			put.append(_slab(ORG + Vector3(0, 1.5, half.y + 0.105), Vector3(10, 3, 0.2)))
		"corner":
			put.append(_slab(ORG + Vector3(0, 1.5, half.y + 0.105), Vector3(10, 3, 0.2)))
			put.append(_slab(ORG + Vector3(-half.x - 0.105, 1.5, 0), Vector3(0.2, 3, 10)))
		"slot":   # (no wider than it is as it stands)
			put.append(_slab(ORG + Vector3(0, 1.5, half.y + 0.105), Vector3(10, 3, 0.2)))
			put.append(_slab(ORG + Vector3(0, 1.5, -half.y - 0.105), Vector3(10, 3, 0.2)))
	player.pivot.rotation.y = 0.0
	await frames(3)
	var from := player.global_position
	var inside := false
	var jump := 0.0
	var spin := 0.0
	for i in 110:
		var was := player.global_position
		var faced: float = player.shown_yaw()
		player.test_input = {"dir": Vector2.ZERO, key: true}
		await frames(1)
		inside = inside or not player._pose_clear(Basis(Vector3.UP, player.shown_yaw()) * player._fit, player.global_position)
		jump = maxf(jump, was.distance_to(player.global_position))
		spin = maxf(spin, absf(wrapf(player.shown_yaw() - faced, -PI, PI)))
	var off := _off(Vector3.FORWARD)
	var gone := Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()
	if how == "slot":
		check(not inside and gone < 0.02, "%s in a slot, %s: only as far as there is room, and never into the walls (%.0f degrees off)" % [t, key, off])
	else:
		check(off < 3.0 and not inside and jump < 0.1 and spin < 0.13, "%s against a %s, %s: its front to the camera (%.1f degrees off, %.2f m aside, at most %.2f m and %.2f rad a step%s)" % [t, how, key, off, gone, jump, spin, ", INTO THE WALL" if inside else ""])
	for w: Node in put:
		w.queue_free()
	await frames(2)


func _run() -> void:
	await frames(5)
	main.start_practice()
	main.role = "demon"
	main.start_round()
	main.rescue_off = true
	player = main.player
	_slab(ORG - Vector3(0, 0.5, 0), Vector3(80, 1, 80))
	await frames(5)

	# ---- knocked over, then Shift: upright, and its writing to your camera ----
	await _be(GRAVE, 2.0)
	player.pivot.rotation.y = 0.8   # (looking from somewhere else)
	player.shoved(Vector3(3, 0, 1))
	await frames(40)
	check(player.is_tipped(), "a gravestone knocked over lies down")
	var lying: float = player.shown_yaw()
	await frames(20)
	check(is_equal_approx(player.shown_yaw(), lying), "...and nothing turns it without Shift")
	var jolt: float = await _hold(Vector2.ZERO, true, 90)
	var view: Vector3 = Basis(Vector3.UP, player.rotation.y + player.pivot.rotation.y) * Vector3.FORWARD
	check(not player.is_tipped() and _off(view) < 3.0, "Shift stands it up with its writing to your camera (%.1f degrees off)" % _off(view))
	check(jolt < 0.15, "...swinging round smoothly (%.2f rad at most in a step)" % jolt)
	# it stays put; Shift and the mouse turn you and your view together, as ever
	var stood: float = player.shown_yaw()
	await _hold(Vector2.ZERO, true, 30)
	check(is_equal_approx(player.shown_yaw(), stood), "...and then stays put")
	player.rotate_y(0.7)   # (what look() does with Shift held)
	await _hold(Vector2.ZERO, true, 30)
	check(absf(wrapf(player.shown_yaw() - stood - 0.7, -PI, PI)) < 0.01, "Shift and the mouse still turn it any way you like")

	# ---- moving with Shift: its front straight back from the way it goes ----
	for w: Array in [[Vector2(0, -1), 0.0, "away from you (W)"], [Vector2(-1, 0), 0.0, "sideways (A)"], [Vector2(1, 0), 0.9, "sideways (D), looking elsewhere"], [Vector2(0.7, -0.7), -2.2, "at a slant"]]:
		await _be(GRAVE, 2.4)
		player.pivot.rotation.y = w[1]
		var before := player.global_position
		await _hold(w[0], true, 60)
		var going := player.global_position - before
		going.y = 0.0
		check(_off(player.velocity) < 4.0, "moving %s with Shift, its writing faces straight back (%.1f degrees off)" % [w[2], _off(player.velocity)])
	# looking round while moving: it follows the new way
	var top := 0.0
	for i in 60:
		player.pivot.rotation.y += 0.03
		top = maxf(top, await _hold(Vector2(0, -1), true, 1))
	await _hold(Vector2(0, -1), true, 20)
	check(_off(player.velocity) < 6.0 and top < 0.15, "looking round while it goes, it keeps facing back along the way it goes (%.1f degrees off, %.2f rad a step)" % [_off(player.velocity), top])
	var last: float = player.shown_yaw()
	await _hold(Vector2.ZERO, true, 40)
	check(absf(wrapf(player.shown_yaw() - last, -PI, PI)) < 0.12, "stopping with Shift held, it stays the way it was")

	# ---- without Shift, as before ----
	await _be(GRAVE, 1.3)
	await _hold(Vector2(-1, 0), false, 60)
	check(absf(wrapf(player.shown_yaw() - 1.3, -PI, PI)) < 0.001, "without Shift it slides along at whatever angle it had")

	# ---- its front, prop by prop ----
	await _be("medieval/flag_red", 0.4)
	await _hold(Vector2(0, -1), true, 60)
	check(_off(player.velocity) < 4.0 and absf(wrapf(player.shown_yaw() + PI * 0.5, -PI, PI)) < 0.1, "a flag flies side on to you")
	await _be("barrel", 0.4)
	await _hold(Vector2(-1, 0), true, 60)
	check(absf(wrapf(player.shown_yaw() - 0.4, -PI, PI)) < 0.001 and PropLib.front("barrel") == null, "a barrel looks the same all round: it doesn't spin for nothing")
	await _be(PropLib.scaled(GRAVE, 1.5), 2.0)
	await _hold(Vector2(0, -1), true, 60)
	check(player.possessed_type.contains("@") and _off(player.velocity) < 4.0, "one resized in Creative has the same front")
	var lost := []
	for t: String in PropLib.ALL_ROUND + PropLib.FRONT_TURN.keys():
		if not PropLib.TYPES.has(t):
			lost.append(t)
	check(lost.is_empty(), "every prop in the tables is one (%s)" % ", ".join(lost))

	await _aimed()
	await _noses()

	# ---- never into a wall, and it still squeezes through gaps ----
	await _be("furniture/couch", 0.0)
	var d: Vector3 = PropLib.dims("furniture/couch")
	var walls := [_slab(ORG + Vector3(0, 1, d.z * 0.5 + 0.2), Vector3(8, 2, 0.2)), _slab(ORG + Vector3(0, 1, -d.z * 0.5 - 0.2), Vector3(8, 2, 0.2))]
	await frames(3)
	await _hold(Vector2(-1, 0), true, 40)
	check(player.global_position.x < ORG.x - 1.0 and absf(player.global_position.z - ORG.z) < 0.2, "a couch in a corridor its own width goes along it, not turned into the walls (%s)" % (player.global_position - ORG).snapped(Vector3.ONE * 0.01))
	for w: Node in walls:
		w.queue_free()

	for t: String in ["stand_mixer", GRAVE, "furniture/couch", "furniture/book_single", "restaurant/oven"]:
		for how: String in ["wall", "corner"]:
			for yaw: float in [PI * 0.5, PI, -PI * 0.5, 0.7]:
				await _against(t, "run" if yaw > 1.0 else "sneak", yaw, how)
	await _against("furniture/couch", "sneak", PI * 0.5, "corner")
	await _against("furniture/couch", "run", PI, "slot")
	await _against("stand_mixer", "sneak", PI * 0.5, "slot")

	# ---- Ctrl does what Shift does, at its own slower pace, and the mouse goes on looking round freely ----
	await _be(GRAVE, 2.0)
	player.pivot.rotation.y = 0.8
	player.shoved(Vector3(3, 0, 1))
	await frames(60)
	for i in 90:
		player.test_input = {"dir": Vector2.ZERO, "sneak": true}
		await frames(1)
	view = Basis(Vector3.UP, player.rotation.y + player.pivot.rotation.y) * Vector3.FORWARD
	check(not player.is_tipped() and _off(view) < 3.0, "Ctrl stands a fallen gravestone up with its writing to your camera (%.1f degrees off)" % _off(view))
	stood = player.shown_yaw()
	for i in 30:
		player.pivot.rotation.y += 0.02   # (what look() does without Shift)
		await frames(1)
	check(is_equal_approx(player.shown_yaw(), stood), "...and looking round with Ctrl held leaves it as it is")
	for i in 60:
		player.test_input = {"dir": Vector2(-1, 0), "sneak": true}
		await frames(1)
	check(_off(player.velocity) < 4.0 and not player.is_tipped(), "moving with Ctrl, its writing faces straight back (%.1f degrees off)" % _off(player.velocity))
	var slow := Vector2(player.velocity.x, player.velocity.z).length()
	await _hold(Vector2(-1, 0), false, 40)
	check(slow < Vector2(player.velocity.x, player.velocity.z).length() * 0.7, "...at crouching speed (%.1f m/s)" % slow)

	player.test_input = {}
	player.unpossess()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
