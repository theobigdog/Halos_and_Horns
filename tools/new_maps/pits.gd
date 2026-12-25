# Where can somebody get stuck on a map: behind the border houses, between a hedge and the edge, down a shaft between two roofs (headless,
# about 20 s a map). A pit is floor under open sky (a flying demon comes down into it, anybody may step off a roof into it) with no way back to the
# demons' start on foot or by climbing. Doors count as open. Prints each one: how big, where, how deep, who fits (demon, a crouched one, or
# only a small disguise 0.24 m across), and says so when there are none. Then the squeezes: where one can stand between the map's edge and
# something solid less than a meter from it. An indoor map: leaks.gd says whether anybody gets out to where these are.
#   godot --headless --path . -s res://tools/new_maps/pits.gd -- [--map=res://maps/last_call.json] [--band=9] [--cell=0.12]
# No map named: every built-in one. --band: only that many meters in from the edge are felt out (0: all of the map, slower).
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Bodies = preload("res://scripts/bodies.gd")
const CLIMB := 2.4      # m a demon gets up by jumping and pulling themselves up (as reach.py has it)
const SMALL := 0.12     # radius of the small disguise
const FOOT := 128

var cell := 0.12
var band := 9.0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var paths := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			paths.append(a.trim_prefix("--map="))
		elif a.begins_with("--band="):
			band = float(a.trim_prefix("--band="))
		elif a.begins_with("--cell="):
			cell = float(a.trim_prefix("--cell="))
	if paths.is_empty():
		paths = MapData.BUILT_IN.duplicate()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.graphics == null or main.world_root == null or main.player == null:
		await process_frame
	for path: String in paths:
		var m: Dictionary = MapData.clean(JSON.parse_string(FileAccess.get_file_as_string(path)))
		await main.load_map(m)
		for leaf: Node in main.world_root.find_children("Leaf*", "StaticBody3D", true, false):   # (doors open: E)
			leaf.collision_layer = 0
		for i in 4:
			await physics_frame
		_feel(main, m)
	OS.kill(OS.get_process_id())


func _feel(main: Node, m: Dictionary) -> void:
	var began := Time.get_ticks_msec()
	var space: PhysicsDirectSpaceState3D = main.world_root.get_world_3d().direct_space_state
	var shapes := []
	for k: float in [1.0, 0.62]:
		var c: CapsuleShape3D = Bodies.make_shape("demon")
		c.height = maxf(c.height * k, c.radius * 2.0 + 0.05)
		shapes.append([c, c.height])
	var ball := SphereShape3D.new()
	ball.radius = SMALL
	shapes.append([ball, SMALL * 2.0])
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.collision_mask = 1
	var half: float = m["size"] + 0.5
	var top: float = float(m["ceiling"]) - 0.2
	var n := int(half * 2.0 / cell)
	var spots := {}      # column -> [index, ...]
	var at := PackedVector3Array()
	var who := PackedByteArray()
	var sky := PackedByteArray()
	for i in n:
		for j in n:
			var x := -half + (i + 0.5) * cell
			var z := -half + (j + 0.5) * cell
			if main.EDGE.past(x, z) > 0.5 - SMALL or (band > 0.0 and main.EDGE.within(x, z, band)):
				continue
			var y := top
			var open := true
			for storey in 8:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y, z), Vector3(x, -3.0, z), 1))
				if hit.is_empty():
					break
				var fy: float = hit["position"].y
				var under := open
				open = false
				y = fy - 0.06
				if not hit["collider"] is StaticBody3D:
					continue
				var steep: bool = hit["normal"].y < 0.6   # (nobody stands on a cornice, but over it and down they go)
				if steep and not under:
					continue
				var fits := 0
				for k in 0 if steep else 3:
					ask.shape = shapes[k][0]
					ask.transform = Transform3D(Basis.IDENTITY, Vector3(x, fy + 0.03 + float(shapes[k][1]) * 0.5, z))
					if space.intersect_shape(ask, 1).is_empty():
						fits |= 1 << k
				var over := steep
				if fits == 0 and under and not steep:   # (nor right beside a box or a ledge: over it they go as well, up to what they climb)
					for up in 6:
						ask.transform.origin.y += CLIMB / 6.0
						over = over or space.intersect_shape(ask, 1).is_empty()
				var foot := fits == 0 and under and not over   # (the foot of something high: only whoever drops off it passes there)
				if fits > 0 or over or foot:
					var c := i * n + j
					if not spots.has(c):
						spots[c] = []
					spots[c].append(at.size())
					at.append(Vector3(x, fy, z))
					who.append(fits if not foot else FOOT)
					sky.append(1 if under else 0)
	# who gets back: outward from everything the demons' start leads to, against the way they would walk (down any drop, up no more than CLIMB).
	# With a band the start is not in it: the band's inner rim, at floor height, is where people come from.
	var back := PackedByteArray()
	back.resize(at.size())
	var todo := PackedInt32Array()
	for s in at.size():
		var p := at[s]
		var rim: bool = band > 0.0 and main.EDGE.past(p.x, p.z) < -band + cell * 2.0
		if rim or (band <= 0.0 and p.distance_to(main.DEMON_SPAWN) < 1.0):
			back[s] = 1
			todo.append(s)
	_spread(todo, back, spots, at, who, n, half)
	# the rest, in lots that hang together
	var lots := []
	var seen := back.duplicate()
	for s in at.size():
		if seen[s] or not sky[s] or who[s] in [0, FOOT]:
			continue
		var lot := _lot(s, seen, spots, at, who, n, half)
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var fits := 0
		var room := 0
		for q in lot:
			if not who[q] in [0, FOOT]:
				lo = lo.min(at[q])
				hi = hi.max(at[q])
				fits |= who[q]
				room += 1
		lots.append([room * cell * cell, lo, hi, fits])
	lots.sort_custom(func(a, b): return a[0] > b[0])
	var tight := PackedByteArray()
	tight.resize(at.size())
	tight.fill(1)
	for s in at.size():
		var p := at[s]
		var past: float = main.EDGE.past(p.x, p.z)
		if who[s] in [0, FOOT] or past < -0.5:
			continue
		var inn: Vector2 = main.EDGE.inward(p.x, p.z)
		var from := p + Vector3(0, 0.3, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(inn.x, 0, inn.y) * (0.5 + past), 1)).is_empty():
			tight[s] = 0
	var squeezes := []
	for s in at.size():
		if tight[s] == 0:
			var lo := at[s]
			var hi := at[s]
			var fits := 0
			var lot := _lot(s, tight, spots, at, who, n, half)
			for q in lot:
				lo = lo.min(at[q])
				hi = hi.max(at[q])
				fits |= who[q]
			if maxf(hi.x - lo.x, hi.z - lo.z) > 0.8:
				squeezes.append([lot.size() * cell * cell, lo, hi, fits])
	squeezes.sort_custom(func(a, b): return a[0] > b[0])
	print("%s: %d spots of floor felt out, %d pits, %d squeezes along the edge (%.0f s)" % [str(m["name"]), at.size(), lots.size(), squeezes.size(), (Time.get_ticks_msec() - began) / 1000.0])
	for l in lots.slice(0, 40) + squeezes.slice(0, 40).map(func(q): return q + [true]):
		print(("   a squeeze: " if l.size() > 4 else "   a pit: ") + "%.2f m2, x %.1f to %.1f, z %.1f to %.1f, floor at %.1f to %.1f: %s" % [l[0], l[1].x, l[2].x, l[1].z, l[2].z, l[1].y, l[2].y,
				"a demon" if l[3] & 1 else "a crouched demon" if l[3] & 2 else "a small disguise"])


# Marks everything a body can get to `back` from.
func _spread(todo: PackedInt32Array, back: PackedByteArray, spots: Dictionary, at: PackedVector3Array, who: PackedByteArray, n: int, half: float) -> void:
	while not todo.is_empty():
		var s := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		for q in _near(s, spots, at, n, half):
			if back[q] == 0 and at[q].y >= at[s].y + (CLIMB if who[s] == FOOT else -CLIMB):
				back[q] = 1
				todo.append(q)


func _lot(from: int, seen: PackedByteArray, spots: Dictionary, at: PackedVector3Array, who: PackedByteArray, n: int, half: float) -> PackedInt32Array:
	var out := PackedInt32Array([from])
	seen[from] = 1
	var k := 0
	while k < out.size():
		for q in _near(out[k], spots, at, n, half):
			if seen[q] == 0 and who[q] != FOOT and absf(at[q].y - at[out[k]].y) <= CLIMB:
				seen[q] = 1
				out.append(q)
		k += 1
	return out


func _near(s: int, spots: Dictionary, at: PackedVector3Array, n: int, half: float) -> PackedInt32Array:
	var i := int((at[s].x + half) / cell)
	var j := int((at[s].z + half) / cell)
	var out := PackedInt32Array()
	for di in [-1, 0, 1]:
		for dj in [-1, 0, 1]:
			for q in spots.get((i + di) * n + j + dj, []):
				if q != s:
					out.append(q)
	return out
