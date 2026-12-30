# A Teleport puts you down where the body you have just now has room (Dec 29): your own or a disguise's, turned as it is, by a wall, in a
# corner and among loose things; as near the aimed spot as there is room, never on the far side of a wall or a ceiling. With no room near there
# nothing is paid. The host has you at the very same spot, though it heard a moment ago which way you face, and turning on while its answer
# is on its way puts nobody into a wall either.
#   godot --headless --fixed-fps 60 -s res://tests/test_teleport_room.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Unstick = preload("res://scripts/unstick.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")

const FORMS := ["", "barrel", "crate", "bench", "halloween/gravestone", "outhouse_prop_garden", "furniture/bed_double_B"]
const WALL := 0.2        # m: from its middle to its face
const DEEP := 0.012      # m: standing against something counts as in it no sooner than this (test_kept_out.gd)

var main: Node
var p: Node
var failures := 0
var said := []           # what the demon's game asked the host for: [origin, dir, point]
var no_room := 0


# The host's end of it, only as far as a Teleport goes.
class Host extends Node:
	var is_host := true
	var only_to := 0         # (net_game.gd: nobody's touch is being told just now)
	var put := Vector3.INF
	func send_fx(_kind: String, _args: Array, _except := -1) -> void:
		pass
	func send_fx_near(_kind: String, _args: Array, _reach: float, _except: int) -> void:
		pass
	func send_fx_to(_id: int, _kind: String, _args: Array) -> void:
		pass
	func kept_from(_id: int, _kind: String) -> bool:
		return false
	func teleport_player(_id: int, dest: Vector3) -> void:
		put = dest


func _initialize() -> void:
	seed(29)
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
	await _by_a_wall()
	await _loose()
	await _no_room()
	await _ceiling()
	await _late()
	print("%d failed" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _round(pieces: Array) -> void:
	main.load_map(MapData.clean({"size": 40, "ceiling": 20, "random_props": 0, "pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(5)
	main.role = "demon"
	main.start_round()
	await frames(1)
	if main.state == main.State.HIDING:
		main.time_left = 0.0
	await frames(5)
	main.time_left = 100000.0
	p = main.player
	p.frozen = false
	p.loadout["demon"] = ["teleport", "fly"]
	if not p.skill_used.is_connected(_asked):
		p.skill_used.connect(_asked)
		if p.has_signal("no_landing"):
			p.no_landing.connect(func() -> void: no_room += 1)


func _asked(id: String, origin: Vector3, dir: Vector3, point: Vector3, _index: int) -> void:
	if id == "teleport":
		said.append([origin, dir, point])


func _block(at: Vector3, size: Vector3) -> Dictionary:
	return {"type": "block", "pos": [at.x, at.y, at.z], "size": [size.x, size.y, size.z], "color": "808080"}


# Stand at `from` as `form`, turned by `turn` against the view, look at `at`, and use it. [used, the aimed spot, Hatred spent]
func _go(form: String, from: Vector3, at: Vector3, turn := 0.0) -> Array:
	p.test_input = {}
	if p.possessed_type != form:
		if p.possessed_type != "":
			p._leave_possessed()
		p.possessed_type = form
		p._apply_form()
	p.velocity = Vector3.ZERO
	p.teleport_to(from)
	p.hatred = 100.0
	p.skill_cd.clear()
	p.skill_lock = 0.0
	for i in 3:   # (the camera hangs behind: till the crosshair is on it)
		var to: Vector3 = at - (p.camera.global_position if i > 0 else from + Vector3.UP * 1.6)
		p.rotation.y = atan2(-to.x, -to.z)
		p.pivot.rotation = Vector3(atan2(to.y, Vector2(to.x, to.z).length()), 0, 0)
		p.visual_root.rotation.y = turn if form != "" else 0.0
		await frames(1)
		p._update_boom(1.0)
	p._sync_shape()
	p.force_update_transform()
	# (where that is, as player.gd aims it)
	var dir: Vector3 = -p.camera.global_basis.z
	var hit: Dictionary = p._aim_ray(150.0)
	var spot: Vector3 = hit["position"] - dir * 0.5 if not hit.is_empty() else Vector3.INF
	said.clear()
	return [p.use_skill(0), spot, 100.0 - p.hatred]


# In anything solid (or loose too), as we are right now?
func _in_it(things := false, by := 0.0) -> bool:
	p._sync_shape()
	p.force_update_transform()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = p.shape_node.shape if by <= 0.0 else Unstick._slimmer(p.shape_node.shape, by)
	q.transform = p.shape_node.global_transform
	q.collision_mask = 3
	q.exclude = [p.get_rid()]
	for h in p.get_world_3d().direct_space_state.intersect_shape(q, 32):
		if things or Unstick._solid(h["collider"]):
			return true
	return false


# How far our box or body reaches toward z, turned as it is.
func _reach_z() -> float:
	var s: Shape3D = p.shape_node.shape
	var b: Basis = p.shape_node.global_basis
	if s is BoxShape3D:
		return absf(b.x.z) * s.size.x * 0.5 + absf(b.y.z) * s.size.y * 0.5 + absf(b.z.z) * s.size.z * 0.5
	return s.radius


# What the host makes of it, who last heard of them a little way off and turned a little less: where it has them.
func _host_puts(from: Vector3, late: float) -> Vector3:
	var r = RemotePlayer.new()
	main.round_root.add_child(r)
	r.snap = true
	r.apply_state(from + Vector3(0.2, 0, 0.3), p.shown_yaw() - late, p.possessed_type, "demon")
	r.set_pose(p.prop_pose())
	r.force_update_transform()
	var host := Host.new()
	var were := [main.mode, main.net]
	main.mode = "online"
	main.net = host
	main.authority_skill(r, 2, "teleport", said[0][0], said[0][1], said[0][2], -1)
	main.mode = were[0]
	main.net = were[1]
	var put := host.put
	host.free()
	r.free()
	return put


func _by_a_wall() -> void:
	# (a wall across, and one that makes a corner with it)
	await _round([_block(Vector3(0, 2, -6), Vector3(24, 4, WALL * 2.0)), _block(Vector3(8, 2, 0), Vector3(WALL * 2.0, 4, 11.6))])
	var face := -6.0 + WALL
	for form: String in FORMS:
		var who := form if form != "" else "in their own body"
		var goes := 0
		var into := 0
		var past := 0
		var off := 0.0
		var other := 0
		var stays := 0
		for at: Vector3 in [Vector3(-4, 1.0, face), Vector3(-1, 0.3, face), Vector3(2, 2.2, face), Vector3(7.5, 0.6, face), Vector3(0, 0.02, face + 0.1)]:
			for turn: float in [0.0, 0.6, 1.4]:
				var from := Vector3(at.x * 0.5, 0.05, 1.0)
				var r: Array = await _go(form, from, at, turn)
				if not r[0] or r[2] <= 0.0:
					continue
				goes += 1
				var to: Vector3 = p.global_position
				into += int(_in_it(true))
				past += int(to.z < face or to.x > 8.0 - WALL)
				# (no further from it than it takes to be clear: straight back from the wall, and in the corner from the other too)
				var need := maxf(face + _reach_z() - r[1].z, 0.0)
				if at.x < 5.0:
					off = maxf(off, Vector2(to.x - r[1].x, to.z - r[1].z).length() - need)
				var host := _host_puts(from, 0.12)
				other += int(host == Vector3.INF or Vector2(host.x - to.x, host.z - to.z).length() > 0.001)
				for i in 40:
					await physics_frame
					stays += int(_in_it(false, DEEP))
		check(goes == 15, "%s, a Teleport to the foot of a wall and into a corner: used %d times of 15" % [who, goes])
		check(into == 0 and stays == 0, "%s: clear of the wall as they land (%d of %d in it), and after (%d steps)" % [who, into, goes, stays])
		check(past == 0, "%s: on this side of it (%d past it)" % [who, past])
		check(off < 0.25, "%s: no further from the aimed spot than it takes (%.2f m more)" % [who, off])
		check(other == 0, "%s: the host has them where their own game does (%d elsewhere)" % [who, other])


func _loose() -> void:
	var things := [_block(Vector3(0, 2, -6), Vector3(24, 4, WALL * 2.0))]
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		things.append({"type": "prop", "prop": "crate", "pos": [x, 0.02, -5.2]})
	await _round(things)
	for form: String in ["", "crate", "bench", "outhouse_prop_garden"]:
		var into := 0
		var goes := 0
		var high := 0.0
		for x: float in [-3.0, -2.0, -0.6, 0.0, 1.0]:
			var r: Array = await _go(form, Vector3(x * 0.5, 0.05, 1.0), Vector3(x, 0.4, -5.6), 0.5)
			goes += int(r[0])
			into += int(_in_it(true))
			high = maxf(high, p.global_position.y)
			_far_off()
		check(goes == 5 and into == 0, "%s among loose crates by a wall: into neither (%d of %d)" % [form if form != "" else "their own body", into, goes])
		check(high < 0.2, "...and on the floor, where there is room beside them (%.2f m up)" % high)


# (before they shove anything about)
func _far_off() -> void:
	p.global_position = Vector3(0, 0.1, 12)


# Down a passage narrower than they are, with the open right behind its walls.
func _no_room() -> void:
	await _round([_block(Vector3(-0.6, 2, -8), Vector3(0.2, 4, 12)), _block(Vector3(0.6, 2, -8), Vector3(0.2, 4, 12)), _block(Vector3(0, 2, -14), Vector3(1.4, 4, 0.2))])
	for form: String in ["outhouse_prop_garden", "furniture/bed_double_B", "apple", ""]:
		var d: float = minf(PropLib.dims(form).x, PropLib.dims(form).z) if form != "" else 0.5
		var from := Vector3(0, 0.05, 2.5)
		no_room = 0
		var r: Array = await _go(form, from, Vector3(0, 0.3, -9.0))
		var to: Vector3 = p.global_position
		if d < 1.0:
			check(r[0] and absf(to.x) < 0.5 and to.z < -7.0 and to.z > -13.9, "%s fits into a passage a metre wide, and lands in it (%.2v)" % [form if form != "" else "their own body", to])
		else:
			check(not r[0] and r[2] == 0.0 and not p.skill_cd.has("teleport") and to.distance_to(from) < 1.0,
					"%s has no room in a passage a metre wide: stays where it is, nothing paid (%.0f), no wait (%.2v)" % [form, r[2], to])
			check(no_room == 1 and said.is_empty(), "...and is told why; the host isn't asked")
			# (one that asks all the same, as an older game would)
			said = [[from, Vector3.FORWARD, r[1]]]
			check(_host_puts(from, 0.0) == Vector3.INF, "...nor would the host put it there")


func _ceiling() -> void:
	# (a floor 3 m up, thinner than the half metre a Teleport stops short; open at z 0)
	await _round([_block(Vector3(0, 3.0, -8), Vector3(16, 0.2, 16))])
	for form: String in ["", "crate"]:
		var who := form if form != "" else "in their own body"
		var r: Array = await _go(form, Vector3(0, 0.05, -4.0), Vector3(0, 2.9, -9.0))
		check(r[0] and p.global_position.y < 0.5, "%s, aimed at the ceiling: under it, not on the floor above (%.2v)" % [who, p.global_position])
		check(not _in_it(), "...and not in it")
		r = await _go(form, Vector3(0, 0.05, 7.0), Vector3(0, 2.95, 0.0))
		check(r[0] and not _in_it(), "%s, aimed at the edge of it from outside: into nothing (%.2v)" % [who, p.global_position])
		_far_off()
	# (over the edge of a roof one looks up at, as ever: aimed a little under it, and it is no wall)
	var spot: Vector3 = main.teleport_dest(Vector3(0, 0, 7), Vector3(0, 2.6, -0.3))
	check(spot.y > 3.0, "aimed close under the edge of a roof: up on it (%.2v)" % spot)


# Asked for as a bench along the wall, and turned across while the answer is on its way.
func _late() -> void:
	await _round([_block(Vector3(0, 2, -6), Vector3(24, 4, WALL * 2.0))])
	for turn: float in [0.8, PI * 0.5, 2.6]:
		await _go("bench", Vector3(0, 0.05, 1.0), Vector3(0, 0.6, -6.0 + WALL))
		var dest: Vector3 = p.global_position - Vector3.UP * 0.05
		p.global_position = Vector3(0, 0.05, 3.0)
		p.rotation.y += turn
		var view: float = p.rotation.y
		p.teleport_to(dest)
		check(not _in_it() and is_equal_approx(p.rotation.y, view), "a bench turned by %.1f before the answer came: not in the wall, and the view stays" % turn)
