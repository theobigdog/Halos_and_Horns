# Takes out of scripts/roof_solids.gd the pieces that would shut someone in (a moulding round the Demon School's turret
# held a demon between itself and the roof for good, Dec 21). Beside every piece a demon, an angel, a crate and a book are pushed
# up against it, then try to leave eight ways, hopping. Whoever can't get 1 m away with the pieces there, but can without
# them, was shut in by them: the pieces round that spot go, and it's tried again until nobody is. Run it after every
# tools/make_roof_solids.gd, with the same --kinds:
#   godot --headless --fixed-fps 60 -s res://tools/free_roof_solids.gd          (-- --kinds=barn,shop for only those;
#   --dry: only says what it finds, and KEEP lines instead of writing)
extends SceneTree

const ORG := Vector3(300, 0, 300)
const Maker := preload("res://tools/make_roof_solids.gd")
const RS := preload("res://scripts/roof_solids.gd")
const HB := preload("res://scripts/hollow_buildings.gd")
const Bodies := preload("res://scripts/bodies.gd")
const WHO := ["demon", "angel", "crate", "book"]
const WIDE := [0.23, 0.35, 0.55, 0.4]   # m from the middle, and how tall each is
const TALL := [1.12, 1.7, 0.9, 0.3]
const STEP := 0.5
const PUSH := 45         # frames against the piece...
const TRY := 80          # ...and then trying to leave
const AT_ONCE := 50


var main: Node


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _shape(k: int) -> Array:
	if k < 2:   # (as big as they are by the standard rules: bodies.gd)
		var by := 0.66 if k == 0 else 1.0
		var c := CapsuleShape3D.new()
		c.radius = Bodies.BODY_RADIUS * by
		c.height = Bodies.BODY_HEIGHT * by
		return [c, c.height * 0.5]
	var b := BoxShape3D.new()
	b.size = Vector3(0.9, 0.9, 0.9) if k == 2 else Vector3(0.6, 0.3, 0.4)
	return [b, b.size.y * 0.5]


# Where someone could stand beside each piece: spot -> [place, the way to the piece].
func _spots(list: Array, space: PhysicsDirectSpaceState3D) -> Dictionary:
	var out := {}
	for r: Array in list:
		var top := [Vector3(r[0], r[4], r[1]), Vector3(r[2], r[5], r[1]), Vector3(r[2], r[6], r[3]), Vector3(r[0], r[7], r[3])]
		var mid: Vector3 = (top[0] + top[2]) * 0.5
		for side in 4:
			var a: Vector3 = top[side]
			var b: Vector3 = top[(side + 1) % 4]
			var away := (b - a).cross(Vector3.UP).normalized()
			if away.dot((a + b) * 0.5 - mid) < 0.0:
				away = -away
			for t: float in [0.1, 0.5, 0.9]:
				for lift: float in [0.05, 1.5]:
					var p := ORG + a.lerp(b, t) + away * 0.37 + Vector3.UP * lift
					var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 3.5))
					if not h.is_empty() and (h["normal"] as Vector3).y > 0.6:
						var q: Vector3 = (h["position"] as Vector3) - ORG
						out[Vector3i((q / (0.25 if list.size() < 150 else 0.45)).round())] = [q, -away]
	return out


# Where each can come into a spot from: clear of everything, there or from above (nobody arrives inside a roof). -1: from
# nowhere.
func _come_in(k: int, at: Vector3) -> float:
	var sh := _shape(k)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh[0]
	if main.player:
		q.exclude = [main.player.get_rid()]
	for up in 7:
		var lift := 0.1 + 0.25 * up
		q.transform = Transform3D(Basis.IDENTITY, ORG + at + Vector3.UP * (float(sh[1]) + lift))
		if root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return lift
	return -1.0


# Which of them can't get away: "who|spot" -> where they were held.
func _held(jobs: Array, spots: Dictionary) -> Dictionary:
	var out := {}
	for k in WHO.size():
		var mine := jobs.filter(func(j: Array) -> bool: return j[0] == k)
		var sh := _shape(k)
		for from in range(0, mine.size(), AT_ONCE):
			var bodies: Array[CharacterBody3D] = []
			for j in range(from, mini(from + AT_ONCE, mine.size())):
				for d in 8:
					var c := CharacterBody3D.new()
					c.collision_layer = 0
					c.floor_max_angle = deg_to_rad(50.0)
					var cs := CollisionShape3D.new()
					cs.shape = sh[0]
					cs.position.y = sh[1]
					c.add_child(cs)
					root.add_child(c)
					c.global_position = ORG + spots[mine[j][1]][0] + Vector3.UP * float(mine[j][2])
					bodies.append(c)
			var starts: Array[Vector3] = []
			var best: Array[float] = []
			var loose := []
			loose.resize(bodies.size() / 8)
			loose.fill(false)
			for f in PUSH + TRY:
				if f == PUSH:
					for c in bodies:
						starts.append(c.global_position)
						best.append(0.0)
				if f > PUSH and not loose.has(false):
					break
				for i in bodies.size():
					if loose[i / 8]:
						continue   # (someone got away from there: that will do)
					var c := bodies[i]
					var dir: Vector3 = spots[mine[from + i / 8][1]][1] if f < PUSH else Vector3(cos(TAU * (i % 8) / 8.0), 0, sin(TAU * (i % 8) / 8.0))
					var vy: float = -0.5 if c.is_on_floor() else c.velocity.y - (0.22 if c.velocity.y > 0.0 else 0.33)   # (the game's own hop, 1.2 m)
					if f >= PUSH and f % 30 == 5:
						vy = 5.6
					c.velocity = dir * 4.5 + Vector3.UP * vy
					c.move_and_slide()
					if c.is_on_wall():
						_step_up(c, dir)
					if f >= PUSH:
						var off := c.global_position - starts[i]
						if Vector2(off.x, off.z).length() > 0.7:
							best[i] = maxf(best[i], off.length())
							if best[i] >= 1.0:
								loose[i / 8] = true
				await physics_frame
			for j in range(0, bodies.size(), 8):
				var far := 0.0
				for d in 8:
					far = maxf(far, best[j + d])
				if far < 1.0:
					out["%d|%s" % [k, mine[from + j / 8][1]]] = [mine[from + j / 8], starts[j] - ORG]
			for c in bodies:
				c.queue_free()
	return out


# (as the player walks straight up a low ledge)
func _step_up(c: CharacterBody3D, dir: Vector3) -> void:
	var xf := c.global_transform
	var up := xf.translated(Vector3.UP * STEP)
	if c.test_move(xf, Vector3.UP * STEP) or c.test_move(up, dir * 0.2):
		return
	var land := KinematicCollision3D.new()
	if c.test_move(up.translated(dir * 0.2), Vector3.DOWN * (STEP + 0.05), land) and land.get_normal().y > 0.7:
		c.global_position = up.origin + dir * 0.2 + land.get_travel()


# The dummies can't mantle or slide as a player can, so they only point out where to look: the player himself, in each
# shape, is the one who has to be stuck.
func _really(some: Dictionary, spots: Dictionary) -> Dictionary:
	var out := {}
	var pl: CharacterBody3D = main.player
	for h: String in some:
		var who: String = WHO[some[h][0][0]]
		var spot: Array = spots[some[h][0][1]]
		if pl.possessed_type != "":
			pl.unpossess()
		pl.global_position = ORG + Vector3(0, 60, 0)
		main.time_left = 999.0
		main.role = "angel" if who == "angel" else "demon"
		if pl.role != main.role:
			pl.set_role(main.role)
		if who == "crate" or who == "book":
			pl.force_possess({"crate": "crate", "book": "books"}[who])
		for go in 3:   # (dropping in from three heights: whether he wedges is a matter of centimetres)
			pl.global_position = ORG + spot[0] + Vector3.UP * (float(some[h][0][2]) + 0.4 * go)
			pl.velocity = Vector3.ZERO
			await _go(spot[1], PUSH, false)
			var was := pl.global_position
			var far := 0.0
			for e in 8:
				await _go(Vector3(cos(TAU * e / 8.0), 0, sin(TAU * e / 8.0)), 45, true)
				far = maxf(far, pl.global_position.distance_to(was))
				if far > 1.0:
					break
			if far < 1.0:
				out[h] = [some[h][0], was - ORG]
				break
	if pl.possessed_type != "":
		pl.unpossess()
	pl.global_position = ORG + Vector3(60, 60, 0)
	return out


func _go(dir: Vector3, n: int, hop: bool) -> void:
	var pl: CharacterBody3D = main.player
	for i in n:
		pl.pivot.rotation.y = wrapf(atan2(-dir.x, -dir.z) - pl.rotation.y, -PI, PI)
		pl.test_input = {"dir": Vector2(0, -1), "jump": hop and i % 30 == 5}
		await physics_frame
	pl.test_input = {}


func _put(kind: String, look: int, key: String, list: Array) -> Node3D:
	RS._shapes.erase(key)
	HB._cache.clear()
	RS.off = list.is_empty()
	RS.trial = {} if list.is_empty() else {key: Maker.pack(list)}
	var b: Node3D = HB.make(kind, look)
	root.add_child(b)
	b.global_position = ORG
	for i in 3:
		await physics_frame
	return b


func _run() -> void:
	var only := []
	var dry := "--dry" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			only = Array(a.trim_prefix("--kinds=").split(","))
	for i in 5:
		await physics_frame
	main.start_practice()
	main.role = "demon"
	main.start_round()
	main.rescue_off = true
	main._trap_left = INF   # (the game's own rescue off as well, main._tick_trapped: it pulled him out after six seconds, and nobody was ever shut in; Dec 24)
	var space := root.get_world_3d().direct_space_state
	var done := {}   # (looks with the same pieces need only one go)
	var data: Dictionary = RS.DATA.duplicate()
	for kind: String in Maker.KINDS:
		if not only.is_empty() and not kind in only:
			continue
		for look in 4:
			var key := kind if data.has(kind) else "%s:%d" % [kind, look]
			if key == kind and look > 0:
				break
			var sum := kind + str(data[key])
			if done.has(sum):
				data[key] = done[sum]
				continue
			var list: Array = Maker.unpack(data[key])
			var had := list.size()
			var first := 0
			var left := 0
			var near := []   # (after the first time round, only where someone was held)
			for go in 8:
				if list.is_empty():
					break
				var b := await _put(kind, look, key, list)
				var spots := _spots(list, space)
				var jobs := []
				for q: Vector3i in spots:
					if go > 0 and not near.any(func(p: Vector3) -> bool: return p.distance_to(spots[q][0]) < 1.5):
						continue
					for k in WHO.size():
						var lift := _come_in(k, spots[q][0])
						if lift > 0.0:
							jobs.append([k, q, lift])
				var with := await _held(jobs, spots)
				b.queue_free()
				await physics_frame
				# (a dummy that's as stuck without the pieces says nothing about them)
				b = await _put(kind, look, key, [])
				var anyway := await _held(with.values().map(func(w: Array) -> Array: return w[0]), spots)
				for h: String in anyway:
					with.erase(h)
				b.queue_free()
				await physics_frame
				if with.is_empty():
					left = 0
					break
				b = await _put(kind, look, key, list)
				with = await _really(with, spots)
				b.queue_free()
				await physics_frame
				b = await _put(kind, look, key, [])
				var without := await _really(with, spots)
				b.queue_free()
				await physics_frame
				var at := []
				for h: String in with:
					if not without.has(h):
						at.append([with[h][1], with[h][0][0]])
						if go == 0:
							print("SHUT IN %s: a %s at %s" % [key, WHO[with[h][0][0]], (with[h][1] as Vector3).snapped(Vector3.ONE * 0.01)])
				if go == 0:
					first = at.size()
				left = at.size()
				if at.is_empty():
					break
				near = at.map(func(one: Array) -> Vector3: return one[0])
				# (what touches the one who's held; if that's nothing, a little further off, until something goes)
				var before := list.size()
				for wide in range(go, 9):
					list = list.filter(func(r: Array) -> bool:
						for one: Array in at:
							var p: Vector3 = one[0]
							var reach: float = WIDE[one[1]] + 0.06 + (0.05 if wide < 4 else 0.12) * wide
							var tall: float = TALL[one[1]] + (0.1 if wide < 4 else 0.15 * wide)
							if p.x > float(r[0]) - reach and p.x < float(r[2]) + reach and p.z > float(r[1]) - reach and p.z < float(r[3]) + reach \
									and maxf(maxf(r[4], r[5]), maxf(r[6], r[7])) > p.y + (0.05 if wide < 3 else -0.15 * (wide - 2)) \
									and minf(minf(r[4], r[5]), minf(r[6], r[7])) - float(r[8]) < p.y + tall:
								return false
						return true)
					if list.size() < before:
						break
			print("FREE %s: %d shut in at first, %d at last; %d of %d pieces kept" % [key, first, left, list.size(), had])
			done[sum] = "" if list.is_empty() else Maker.pack(list)
			data[key] = done[sum]
			if dry:
				print("KEEP %s %s" % [key, data[key]])
	RS.trial = {}
	if not dry:
		Maker.write(data)
	quit(0)
