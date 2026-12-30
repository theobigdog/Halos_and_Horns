# A ball that bounces stays out of the floor (Dec 26: "When bounced, the balls (volleyball, basketball, beachball) sometimes
# clip into the floor"). Every ball at once as a real prop, a practice bot disguised as one, a player disguised as one, and that
# player as everybody else sees him; how deep its lowest point is DRAWN under the floor, in every picture:
#   E as it was put there, E once it has rolled (however it lies, a bounce goes up), E and then rolling off in the middle of it,
#   dropped from 3.5 m (and nothing heard of him for 0.3 s just before he lands), shoved. And that a real one and a disguise do just the same.
#   godot --headless -s res://tests/test_ball_floor.gd        (by the real clock: what others see goes by it. -- --table: only the numbers)
extends "res://tests/test_shoves.gd"

const BALLS := ["sport_basketball", "sport_volleyball", "sport_beachball", "pool_ball_sunset"]   # (the other volleyball, tennis balls and pickleballs go the same way)
const DEEP := 0.015          # m a ball may sink in, and as much more as its valve stands out (it rolls over it)
const ALIKE := 0.02
const HIGH := 3.5
const NetGame = preload("res://scripts/net_game.gd")
const Bounce = preload("res://scripts/bounce.gd")

signal seen
var quiet := 0       # so many of them don't come
var table := false
var path := false
var puppet: Node3D
var _verts := {}


func _run() -> void:
	table = "--table" in OS.get_cmdline_user_args()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")   # ("sport_basketball,shoved")
	path = only != ""
	await frames(5)
	await start({"size": 40, "pieces": []})
	main.time_left = -1.0
	print("%-26s %-16s | deepest in the floor, mm (and how high its foot got, m): real | bot | player | as others see him" % ["", ""])
	for t: String in BALLS:
		for how: String in ["E", "rolled, then E", "E, then rolls", "dropped", "dropped, word late", "shoved"]:
			if "E" in how and not PropLib.PropAnims.can_animate(t) or only != "" and only != t + "," + how:
				continue
			await _one(t, how)
	print("%d passed, %d failed" % [passes, failures])
	print("ALL PASSED" if failures == 0 else "SOME FAILED")
	quit(1 if failures > 0 else 0)


# (gone for good: one that is still rolling as it is put away comes back to where it was)
func clear(them: Array) -> void:
	for n in them:
		if n == player:
			player.unpossess()
		else:
			n.queue_free()
	await frames(2)


# When the picture is as it will be drawn: after everybody's _process and every tween.
func picture() -> void:
	await process_frame
	create_tween().tween_callback(func(): seen.emit())
	await seen


# The lowest point of what is drawn.
func low(v: Node3D) -> float:
	if v == null:
		return 0.0
	var y := INF
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.get_parent().name == "PropAnim":
			continue
		if not _verts.has(mi.mesh):
			var some := PackedVector3Array()
			var all := mi.mesh.get_faces()
			for i in range(0, all.size(), maxi(1, all.size() / 1500)):
				some.append(all[i])
			_verts[mi.mesh] = some
		var xf := mi.global_transform
		for p: Vector3 in _verts[mi.mesh]:
			y = minf(y, xf.basis.x.y * p.x + xf.basis.y.y * p.y + xf.basis.z.y * p.z + xf.origin.y)
	return y


func look(n: Node3D) -> Node3D:
	return player._prop_visual() if n == player else (puppet._visual if n == puppet else n.get_child(0))


const BESIDE := Vector3(0, 0, 5)   # (he is shown a bit further on: in the way of his own copy he'd bump into himself)

func tell() -> void:   # (what goes out about him, 30 times a second)
	if quiet > 0:
		quiet -= 1
		return
	puppet.apply_state(player.global_position + BESIDE, player.shown_yaw(), player.possessed_type, "demon", Engine.get_physics_frames() / 60.0)
	puppet.set_pose(NetGame._clean_pose(player.prop_pose(), player.possessed_type))


func _one(t: String, how: String) -> void:
	var r := real(t, Vector3(-10, HIGH if "dropped" in how else 0.0, -8))
	var b := bot(t, Vector3(-10, HIGH if "dropped" in how else 0.0, 0))
	await hide_as(t, Vector3(-10, 0, 8))
	puppet = load("res://scripts/remote_player.gd").new()
	main.add_child(puppet)
	puppet.collision_layer = 0
	puppet.collision_mask = 0
	var all := [r, b, player, puppet]
	if how == "rolled, then E":
		for n in [r, b, player]:
			main.bump(n, Vector3(3.1, 0, 0.4), null)
		for i in 260:
			await physics_frame
			if i % 2 == 0:
				tell()
	for i in 12:   # (the others have seen him before he does anything)
		await physics_frame
		if i % 2 == 0:
			tell()
	var pressed := func():
		PropLib.PropAnims.press(look(r), t, 1)
		PropLib.PropAnims.press(look(b), t, 1)
		player._anim_cd = 0.0
		player.try_animate()
		puppet.play_anim(player.anim_presses)
	if "dropped" in how:
		player.global_position = Vector3(-10, HIGH, 8)
		main.knock_prop(r.get_meta("prop_index"), Vector3.ZERO)
	if "E" in how:
		pressed.call()
	if how == "shoved":
		for n in [r, b, player]:
			main.bump(n, Vector3(6.0, 0, 0), null)
	var deep := [0.0, 0.0, 0.0, 0.0]
	var high := [0.0, 0.0, 0.0, 0.0]
	var from := Time.get_ticks_msec()
	var long := 3300 if "E" in how else 2000
	var i := 0
	var hushed := false
	var lost := ""
	var told := 0
	while Time.get_ticks_msec() - from < long:
		await picture()
		i += 1
		if how == "dropped, word late" and quiet == 0 and not hushed and player.global_position.y < 0.5:
			hushed = true
			quiet = 9   # (0.3 s)
		if Engine.get_physics_frames() >= told + 2:
			told = Engine.get_physics_frames()
			tell()
		if how == "E, then rolls":
			var ms := Time.get_ticks_msec() - from
			player.test_input = {"dir": Vector2(1, 0)} if ms > 250 and ms < 900 else {}
		for j in 4:
			if look(all[j]) == null:
				lost = "%s has no look any more (he is \"%s\", %s)" % [["the real one", "the bot", "the player", "his picture"][j], player.possessed_type, player.role]
			var y := low(look(all[j]))
			deep[j] = maxf(deep[j], -y)
			high[j] = maxf(high[j], y)
		if path and i % 6 == 0:
			print("  %.2f s  %s" % [(Time.get_ticks_msec() - from) / 1000.0, "   ".join(all.map(func(n): return "%s foot %.3f" % [n.global_position, low(look(n))]))])
	player.test_input = {}
	var valve := 0.0
	for mi: MeshInstance3D in look(r).find_children("*", "MeshInstance3D", true, false):
		if _verts.has(mi.mesh):
			var to_look := look(r).global_transform.affine_inverse() * mi.global_transform
			for p: Vector3 in _verts[mi.mesh]:
				valve = maxf(valve, (to_look * p).distance_to(Vector3(0, PropLib.height(t) * 0.5, 0)) - PropLib.height(t) * 0.5)
	print("%-26s %-16s | %s" % [t, how, " | ".join([0, 1, 2, 3].map(func(j): return "%4.0f (%.2f)" % [deep[j] * 1000.0, high[j]]))])
	if lost != "":
		check(false, "%s, %s: %s" % [t, how, lost])
	if not table:
		check(deep.max() <= DEEP + valve, "%s, %s: it stays out of the floor (at most %.0f mm in it)" % [t, how, deep.max() * 1000.0])
		if not "dropped" in how and how != "E, then rolls" and (how != "shoved" or Bounce.of(t)["spread"] == 0.0):   # (a light one pops up more or less, each in its own way: knock.gd wild())
			check(absf(high[0] - high[1]) < ALIKE and absf(high[0] - high[2]) < ALIKE + 0.02, "...and a disguise goes as high as a real one (%.2f, %.2f and %.2f m)" % [high[0], high[1], high[2]])
	await clear([r, b, player, puppet])
