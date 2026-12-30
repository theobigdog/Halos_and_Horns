# A Minion appears where what it looks like has room (Dec 30), however wide that is: sent to the foot of a wall, into a corner, among loose things.
# Never partly in a wall, never under the floor, then or later: as it is steered, or fidgets there by itself for as long as it lives. As near the
# aimed spot as there is room, on this side of any wall. With no room near there nothing is paid. The host has it at the very same spot, though it
# heard a moment ago which way its owner faces. (Three real screens: test_decoy_net.sh.)
#   godot --headless --fixed-fps 60 -s res://tests/test_decoy_room.gd        (-- --only=wall,fidgets,loose,no_room,house)
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Unstick = preload("res://scripts/unstick.gd")
const NetGame = preload("res://scripts/net_game.gd")

const FORMS := ["", "bench", "furniture/couch", "furniture/bed_double_B", "weapon_shield_heater", "weapon_spear", "barrel", "crate"]
const WALL := 0.2        # m: from its middle to its face
const DEEP := 0.012      # m: standing against something counts as in it no sooner than this (test_kept_out.gd)
const SUNK := 0.02       # m under the floor
const STEER := 20        # steps the key stays down
const WIDE := 0.62       # m: over twice the 0.3 m the skill stops short

var main: Node
var p: Node
var failures := 0
var said := []           # what the demon's game told the host: [point, index, which way it faces]
var no_room := 0


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


# In place of the network (test_host_checks.gd).
class Wire extends MultiplayerAPIExtension:
	var sent := []
	func _rpc(peer: int, _object: Object, method: StringName, args: Array) -> Error:
		sent.append([peer, str(method), args])
		return OK
	func _get_remote_sender_id() -> int:
		return 0
	func _get_unique_id() -> int:
		return 1


func _initialize() -> void:
	seed(30)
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
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	for part: String in ["wall", "fidgets", "loose", "no_room", "house"]:
		if only.is_empty() or part in only:
			await call("_" + part)
	print("%d failed" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures > 0 else 0)


func _round(pieces: Array, size := 40) -> void:
	# (one of each kind far off: a Minion looks like what is on the map)
	for i in FORMS.size():
		if FORMS[i] != "":
			pieces.append({"type": "prop", "prop": FORMS[i], "pos": [-size / 2.0 + 3.0 + i * 3.0, 0.02, size / 2.0 - (3.0 if size < 80 else 9.5)]})
	main.load_map(MapData.clean({"size": size, "ceiling": 20, "random_props": 0, "pieces": pieces}))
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
	p.loadout["demon"] = ["minion", "fly"]
	if not p.skill_used.is_connected(_told):
		p.skill_used.connect(_told)
		if p.has_signal("no_minion_room"):
			p.no_minion_room.connect(func() -> void: no_room += 1)


func _told(id: String, _origin: Vector3, dir: Vector3, point: Vector3, index: int) -> void:
	if id == "minion":
		said.append([point, index, dir])


func _block(at: Vector3, size: Vector3) -> Dictionary:
	return {"type": "block", "pos": [at.x, at.y, at.z], "size": [size.x, size.y, size.z], "color": "808080"}


# From `from`, turned by `turn` (the world's way), look at `at` and use it. The Minion is to look like `form` ("": like us). [it or null, the aimed spot, Hatred spent]
func _send(form: String, from: Vector3, at: Vector3, turn := 0.0) -> Array:
	p.test_input = {}
	var as_we_are := "crate" if form != "" else ""
	if p.possessed_type != as_we_are:
		if p.possessed_type != "":
			p._leave_possessed()
		p.possessed_type = as_we_are
		p._apply_form()
	if is_instance_valid(p.minion):
		p.minion.free()
	p.minion = null
	p.velocity = Vector3.ZERO
	p.global_position = from
	p.hatred = 100.0
	p.skill_cd.clear()
	p.skill_lock = 0.0
	for i in 3:   # (the camera hangs behind: till the crosshair is on it)
		var to: Vector3 = at - (p.camera.global_position if i > 0 else from + Vector3.UP * 1.6)
		p.rotation.y = atan2(-to.x, -to.z)
		p.pivot.rotation = Vector3(atan2(to.y, Vector2(to.x, to.z).length()), 0, 0)
		p.visual_root.rotation.y = turn - p.rotation.y if form != "" else 0.0
		await frames(1)
		p._update_boom(1.0)
	p.pick_minion_form = func() -> String: return form
	var dir: Vector3 = -p.camera.global_basis.z
	var hit: Dictionary = p._aim_ray(30.0)
	var spot: Vector3 = hit["position"] - dir * 0.3 if not hit.is_empty() else Vector3.INF
	said.clear()
	var went: bool = p.use_skill(0)
	if is_instance_valid(p.minion):
		p.minion.force_update_transform()
	return [p.minion if went else null, spot, 100.0 - p.hatred]


# In anything solid (or loose too), by more than `by`?
func _in_it(m: Node3D, by: float, things := false) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = Unstick._slimmer(m._shape.shape, by)
	q.transform = m._shape.global_transform
	q.collision_mask = 3
	q.exclude = [m.get_rid(), p.get_rid()]
	return main.get_world_3d().direct_space_state.intersect_shape(q, 32).any(func(h: Dictionary) -> bool: return things or Unstick._solid(h["collider"]))


# How far it reaches toward z, turned as it is.
func _reach_z(m: Node3D) -> float:
	var s: Shape3D = m._shape.shape
	var b: Basis = m._shape.global_basis
	return absf(b.x.z) * s.size.x * 0.5 + absf(b.y.z) * s.size.y * 0.5 + absf(b.z.z) * s.size.z * 0.5 if s is BoxShape3D else s.radius


# Where the host puts it, who last heard of its owner a little way off and turned a little less. INF: no Minion, and it says so.
func _host_puts(late: float) -> Vector3:
	var host := Host.new()
	host.main = main
	host.is_host = true
	host.phase = "hunting"
	root.add_child(host)
	host.set_process(false)
	host.set_physics_process(false)
	var wire := Wire.new()
	set_multiplayer(wire, host.get_path())
	host.peers = {1: host._new_record("Host"), 2: host._new_record("Guest")}
	for id: int in host.peers:
		host._new_body(host.peers[id])
		host.peers[id]["role"] = "demon"
		host.peers[id]["in_round"] = true
	host.peers[2]["pos"] = p.global_position + Vector3(0.2, 0, 0.3)
	host.peers[2]["yaw"] = p.shown_yaw() - late
	host.minion_spawned(2, said[0][0], said[0][1], said[0][2])
	var at := Vector3.INF
	if host.minions.has(2):
		at = host.minions[2]["pos"]
		host.remotes[host.minions[2]["eid"]].free()
		host.remotes.clear()
	else:
		check(wire.sent.any(func(w: Array) -> bool: return w[0] == 2 and w[1] == "s_minion_gone"), "...the host tells them there is no Minion")
	host.free()
	return at


func _wall() -> void:
	# (a wall across, and one that makes a corner with it)
	await _round([_block(Vector3(0, 2, -6), Vector3(24, 4, WALL * 2.0)), _block(Vector3(8, 2, 0), Vector3(WALL * 2.0, 4, 11.6))])
	var face := -6.0 + WALL
	for form: String in FORMS:
		var who := form if form != "" else "their own body"
		var goes := 0
		var into := 0
		var past := 0
		var off := 0.0
		var other := 0
		var low := 0.0
		var stays := 0
		for at: Vector3 in [Vector3(-4, 1.0, face), Vector3(-1, 0.1, face), Vector3(2, 0.4, face), Vector3(7.6, 0.5, face)]:
			for turn: float in [0.0, 0.6, PI * 0.5]:
				var r: Array = await _send(form, Vector3(at.x * 0.5, 0.05, 1.0), at, turn)
				var m = r[0]
				if m == null or r[2] <= 0.0:
					continue
				goes += 1
				var to: Vector3 = m.global_position
				into += int(_in_it(m, 0.001, true))
				past += int(to.z < face or to.x > 8.0 - WALL)
				if at.x < 5.0:   # (straight back from the wall as far as it takes)
					off = maxf(off, Vector2(to.x - r[1].x, to.z - r[1].z).length() - maxf(face + _reach_z(m) - r[1].z, 0.0))
				p.test_input = {"minion": true}
				for i in 80:
					if i == STEER:
						p.test_input = {}
					await physics_frame
					low = minf(low, m.global_position.y)
					stays += int(_in_it(m, DEEP))
				m.free()
				p.minion = null
				if form == "" or main.map_has_prop_type(form):
					var host := _host_puts(0.12)
					other += int(host.distance_to(to) > 0.001)
		check(goes == 12, "%s, sent to the foot of a wall and into a corner: went %d times of 12" % [who, goes])
		check(low > -SUNK, "%s: never under the floor (%.2f m at the lowest)" % [who, low])
		check(into == 0 and stays == 0, "%s: in nothing as it appears (%d of %d in the wall), nor after that, steered or not (%d steps)" % [who, into, goes, stays])
		check(past == 0, "%s: on this side of the wall (%d past it)" % [who, past])
		check(off < 0.35, "%s: no further from the aimed spot than it takes (%.2f m more)" % [who, off])
		check(other == 0, "%s: the host has it where its owner's game does (%d elsewhere)" % [who, other])


# Every kind that is wide, by a wall, fidgeting as they do, only without the waits.
func _fidgets() -> void:
	var walls := []
	for k in 6:   # (well inside: they wander, and past the last row the ground ends)
		walls.append(_block(Vector3(0, 2, -36 + k * 12), Vector3(76, 4, WALL * 2.0)))
	await _round(walls, 80)
	p.global_position = Vector3(39, 0.1, 33)
	p.frozen = true
	var kinds: Array = PropLib.TYPES.keys().filter(func(k: String) -> bool: return maxf(PropLib.dims(k).x, PropLib.dims(k).z) >= WIDE)
	var sunk := []
	var into := []
	var turned := 0.0
	for first in range(0, kinds.size(), 30):
		var them := []
		for i in mini(30, kinds.size() - first):
			p.minion = null
			p.rotation.y = randf() * TAU
			main._spawn_my_minion(Vector3(-32.0 + i % 5 * 16.0, 0.2, -36.0 + i / 5 * 12.0 + WALL + 0.29), PropLib.type_names().find(kinds[first + i]))
			p.minion.bumped.disconnect(main._on_minion_bumped)   # (which knows of one alone)
			them.append([p.minion, kinds[first + i], p.minion.rotation.y])
		p.minion = null
		for s in 420:
			await physics_frame
			for e: Array in them:
				var m: Node3D = e[0]
				if s % 25 == 24:
					m._fidget_timer = 0.0
				turned += absf(angle_difference(e[2], m.rotation.y))
				e[2] = m.rotation.y
				if m.global_position.y < -SUNK and not e[1] in sunk:
					sunk.append(e[1])
				if s % 5 == 4 and not e[1] in into and _in_it(m, 0.03):
					into.append(e[1])
		for e: Array in them:
			e[0].free()
	check(kinds.size() > 300 and turned / kinds.size() > 1.0, "all %d wide kinds stand by a wall and fidget (%.1f rad each)" % [kinds.size(), turned / kinds.size()])
	check(sunk.is_empty(), "...none goes under the floor (%d: %s)" % [sunk.size(), sunk.slice(0, 5)])
	check(into.is_empty(), "...nor into the wall (%d: %s)" % [into.size(), into.slice(0, 5)])


func _loose() -> void:
	var things := [_block(Vector3(0, 2, -6), Vector3(24, 4, WALL * 2.0))]
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		things.append({"type": "prop", "prop": "crate", "pos": [x, 0.02, -5.2]})
	await _round(things)
	for form: String in ["", "crate", "bench", "furniture/couch"]:
		var into := 0
		var goes := 0
		var high := 0.0
		for x: float in [-3.0, -2.0, -0.6, 0.0, 1.0]:
			var r: Array = await _send(form, Vector3(x * 0.5, 0.05, 1.0), Vector3(x, 0.4, -5.6), 0.5)
			goes += int(r[0] != null)
			into += int(r[0] != null and _in_it(r[0], 0.001, true))
			high = maxf(high, r[0].global_position.y if r[0] != null else 0.0)
			if r[0] != null:
				r[0].free()
		check(goes == 5 and into == 0, "%s among loose crates by a wall: into neither (%d of %d)" % [form if form != "" else "their own body", into, goes])
		check(high < 0.2, "...and on the floor, where there is room beside them (%.2f m up)" % high)


# Down a passage a metre wide, with the open right behind its walls.
func _no_room() -> void:
	await _round([_block(Vector3(-0.6, 2, -8), Vector3(0.2, 4, 12)), _block(Vector3(0.6, 2, -8), Vector3(0.2, 4, 12)), _block(Vector3(0, 2, -14), Vector3(1.4, 4, 0.2))])
	for form: String in ["", "barrel", "furniture/bed_double_B"]:
		var from := Vector3(0, 0.05, 2.5)
		no_room = 0
		var r: Array = await _send(form, from, Vector3(0, 0.3, -9.0))
		if form != "furniture/bed_double_B":
			check(r[0] != null and absf(r[0].global_position.x) < 0.5 and r[0].global_position.z < -7.0 and not _in_it(r[0], 0.001), "%s fits into a passage a metre wide, and stands in it" % [form if form != "" else "their own body"])
			continue
		check(r[0] == null and r[2] == 0.0 and not p.skill_cd.has("minion") and no_room == 1, "%s has none there: no Minion, nothing paid (%.0f), and they are told why" % [form, r[2]])
		check(said.is_empty(), "...the host isn't asked")
		said = [[r[1], PropLib.type_names().find(form), Vector3.FORWARD]]   # (one that asks all the same, as an older game would)
		check(_host_puts(0.0) == Vector3.INF, "...nor would it put one there")


# Walls and floor of a real house are one body.
func _house() -> void:
	await _round([{"type": "building", "kind": "tavern", "pos": [0, 0, 0]}])
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var goes := 0
	var into := 0
	var stays := 0
	var low := 0.0
	for form: String in ["", "bench", "furniture/couch", "weapon_spear"]:
		for k in 12:
			# (from the middle of its ground floor, at the foot of whatever is that way)
			var dir := Vector3(0, -0.12, -1).normalized().rotated(Vector3.UP, TAU * k / 12.0)
			var floor_y: float = main.ground_below(Vector3(0, 1.2, 0)).y
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, floor_y + 1.2, 0), Vector3(0, floor_y + 1.2, 0) + dir * 30.0, 1))
			if hit.is_empty():
				continue
			p.global_position = Vector3(15, 0.1, 15)
			p.rotation.y = TAU * k / 7.0
			p.visual_root.rotation.y = 0.0
			p.minion = null
			main._spawn_my_minion(hit["position"] - dir * 0.3, PropLib.type_names().find(form))
			var m: Node3D = p.minion
			m.force_update_transform()
			goes += 1
			into += int(_in_it(m, 0.005))
			var stood := m.global_position.y
			for i in 90:
				if i % 25 == 24:
					m.set("_fidget_timer", 0.0)
				await physics_frame
				stays += int(_in_it(m, 0.03))
				if main.ground_below(m.global_position, [m]).y > m.global_position.y + SUNK:
					low = minf(low, m.global_position.y - stood)
			m.free()
			p.minion = null
	check(goes > 40 and into == 0 and stays == 0 and low == 0.0, "in a real house: %d sent to the foot of its walls, %d in them, %d steps in them later, %.2f m under its floor" % [goes, into, stays, low])
