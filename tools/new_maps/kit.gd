# What the scripts that write the new built-in maps share (Dec 23 2026): put pieces down, keep them clear of each other and of
# the edge, scatter props to hide as, and save. One script per map sits beside this one:
#   godot --headless -s res://tools/new_maps/<map>.gd [-- --out=res://maps/<map>.json]
# North is -z. A yaw is degrees; a building's front looks to its own +z. Every place and number is a first guess. Not used by the game.
extends RefCounted

const MapData = preload("res://scripts/map_data.gd")
const MapEdge = preload("res://scripts/map_edge.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const PropLib = preload("res://scripts/prop_library.gd")

var map := {}
var pieces := []
var taken := []                 # [middle (x, z), half size (x, z), yaw in radians, what]
var edge: RefCounted
var rng := RandomNumberGenerator.new()
var said := []                  # what went wrong, printed by save()
var floors: Callable            # optional: func(x, z) -> float, how high the floor is there (terraces); left out: 0


# `more` is any other map key: time, weather, backdrop, ceiling, ground_color, wall_color, outline...
var finished := false   # the map is done: save() locks all of it but the props


func _init(name: String, half: float, seed: int, more := {}) -> void:
	map = {"format": 1, "name": name, "author": "Halos & Horns", "size": half, "ceiling": 26, "ground_color": "#6b625e", "wall_color": "#7d726c",
			"random_props": 0, "time": "day", "weather": "clear", "backdrop": "none", "cycle": 0}
	map.merge(more, true)
	edge = MapEdge.of(MapData.clean(map))
	rng.seed = seed


func floor_at(x: float, z: float) -> float:
	return float(floors.call(x, z)) if floors.is_valid() else 0.0


func _yaw_vec(yaw: float) -> Array:
	return [0, snappedf(yaw, 0.1), 0]


func _at(x: float, y: float, z: float) -> Array:
	return [snappedf(x, 0.001), snappedf(y, 0.001), snappedf(z, 0.001)]


# Speaks for a turned box of floor. Pieces put down with check = true complain when they run into it.
func take(x: float, z: float, w: float, d: float, yaw := 0.0, what := "") -> void:
	taken.append([Vector2(x, z), Vector2(w, d) * 0.5, deg_to_rad(yaw), what])


# Metres from a point to the nearest spoken-for box (0 inside one).
func room_at(x: float, z: float) -> float:
	var best := 99.0
	for t: Array in taken:
		best = minf(best, _off(t, Vector2(x, z)))
	return best


func _off(t: Array, p: Vector2) -> float:
	var q: Vector2 = (p - (t[0] as Vector2)).rotated(t[2])   # (a yaw about +y turns x toward -z)
	var d := Vector2(maxf(absf(q.x) - t[1].x, 0.0), maxf(absf(q.y) - t[1].y, 0.0))
	return d.length()


func _clash(x: float, z: float, w: float, d: float, yaw: float, what: String) -> void:
	for ix in 5:
		for iz in 5:
			var p := Vector2(x, z) + Vector2((ix / 4.0 - 0.5) * w, (iz / 4.0 - 0.5) * d).rotated(-deg_to_rad(yaw))
			for t: Array in taken:
				if _off(t, p) <= 0.0:
					said.append("%s at %.1f, %.1f runs into %s" % [what, x, z, t[3]])
					return
			if not edge.within(p.x, p.y, 0.3):
				said.append("%s at %.1f, %.1f goes over the edge" % [what, x, z])
				return


# A building kind. more: look, scale (even), size ([x, y, z] scales), y (over the floor), pad (m kept clear round it, default 0.3), loose = true
# (may touch others, speaks for no floor), or any other map key of the piece ("still", "sign", "dry"...).
func b(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	if not kind in HB.KINDS:
		said.append("no building kind '%s'" % kind)
		return
	var p := {"type": "building", "kind": kind, "look": int(more.get("look", 0)), "pos": _at(x, floor_at(x, z) + float(more.get("y", 0.0)), z), "rot": _yaw_vec(yaw)}
	var k: Array = more.get("size", [more.get("scale", 1.0), more.get("scale", 1.0), more.get("scale", 1.0)])
	if k != [1.0, 1.0, 1.0]:
		p["size"] = k
	_rest(p, more, HB.size(kind) * MapData.vec(k), x, z, yaw, kind)


# A model id from the catalog (walls, floors, cars...). more: as b(), and repeat (copies in a row along its own x).
func m(id: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	if not Models.has(id):
		said.append("no model '%s'" % id)
		return
	var p := {"type": "model", "model": id, "pos": _at(x, floor_at(x, z) + float(more.get("y", 0.0)), z), "rot": _yaw_vec(yaw)}
	var k: Array = more.get("size", [more.get("scale", 1.0), more.get("scale", 1.0), more.get("scale", 1.0)])
	if k != [1.0, 1.0, 1.0]:
		p["size"] = k
	if int(more.get("look", 0)) > 0:
		p["look"] = int(more["look"])
	var s: Array = Models.entry(id).get("size", [1, 1, 1])
	# (a row starts with its first copy centered on the point and runs on along its longer side: its floor is taken where it really is)
	var run := Models.row_step(id, MapData.vec(k)) * (int(more.get("repeat", 1)) - 1)
	var mid := Vector2(x, z) + Vector2(run.x, run.z).rotated(-deg_to_rad(yaw)) * 0.5
	_rest(p, more, Vector3(s[0] * k[0] + absf(run.x), s[1] * k[1], s[2] * k[2] + absf(run.z)), mid.x, mid.y, yaw, id)


func _rest(p: Dictionary, more: Dictionary, s: Vector3, x: float, z: float, yaw: float, what: String) -> void:
	for key in more:
		if not key in ["look", "scale", "size", "y", "pad", "loose"]:
			p[key] = more[key]
	if not more.get("loose", false):
		var pad := float(more.get("pad", 0.3))
		_clash(x, z, s.x, s.z, yaw, what)
		take(x, z, s.x + pad * 2.0, s.z + pad * 2.0, yaw, what)
	pieces.append(p)


# A ground block by its name in GroundBlock.KINDS. y is its underside; top = y + thick. Speaks for no floor.
func g(kind: String, x: float, z: float, w: float, d: float, more := {}) -> void:
	var at := GroundBlock.KINDS.keys().find(kind)
	if at < 0:
		said.append("no ground kind '%s'" % kind)
		return
	var p := {"type": "ground", "look": at, "pos": _at(x, float(more.get("y", 0.0)), z), "rot": _yaw_vec(float(more.get("yaw", 0.0))), "size": [w, float(more.get("thick", 0.12)), d]}
	for key in more:
		if not key in ["y", "yaw", "thick"]:
			p[key] = more[key]
	pieces.append(p)


# Something to hide as, at one spot. y over the floor there. more: scale, state, fixed...
func prop(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	if not PropLib.TYPES.has(id):
		said.append("no prop '%s'" % id)
		return
	if not edge.within(x, z, 0.8):
		said.append("prop %s at %.1f, %.1f is past the edge" % [id, x, z])
		return
	var p := {"type": "prop", "prop": id, "pos": _at(x, floor_at(x, z) + y, z), "rot": _yaw_vec(yaw if yaw >= 0.0 else rng.randf() * 360.0)}
	p.merge(more)
	pieces.append(p)
	take(x, z, 0.8, 0.8, 0.0, id)


# Each of these once, somewhere between r0 and r1 metres of a spot, clear of everything spoken for.
func around(ids: Array, x: float, z: float, r0: float, r1: float, clear := 0.45) -> void:
	for id: String in ids:
		var done := false
		for tries in 60:
			var q := Vector2(x, z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(r0, r1)
			if edge.within(q.x, q.y, 1.3) and room_at(q.x, q.y) >= clear:
				prop(id, q.x, q.y)
				done = true
				break
		if not done:
			said.append("no room for %s round %.1f, %.1f" % [id, x, z])


# Moves the prop `id` nearest to a spot: for the one thing a throw of the dice put half inside another (the rest stay where they fell).
func nudge(id: String, from: Vector2, to: Vector2) -> void:
	var best := {}
	for p: Dictionary in pieces:
		if p["type"] == "prop" and p["prop"] == id and Vector2(p["pos"][0], p["pos"][2]).distance_to(from) < 0.5:
			best = p
	if best.is_empty():
		said.append("no %s to nudge at %.1v" % [id, from])
	else:
		best["pos"] = _at(to.x, floor_at(to.x, to.y), to.y)


# --- goods inside a walk-in building
# stand() puts a copy off to the side; two physics frames later fill() feels its shelves, tables and counters with rays and puts out `many` of
# `ids` in turn, wherever one fits: a flat top `low` to `high` m up under all of it, nothing in its way, 0.6 m from the next, looking into the room.
var copies := {}   # name -> [kind, where the copy stands, x, z, yaw, [Vector2, ...] of what is in it]

func stand(name: String, kind: String, look: int, x: float, z: float, yaw: float, tree: SceneTree) -> void:
	var node: Node3D = HB.make(kind, look)
	node.position = Vector3(60.0 * copies.size(), 0, 500)
	tree.root.add_child(node)
	copies[name] = [kind, node.position, x, z, yaw, []]


func fill(name: String, many: int, ids: Array, tree: SceneTree, low := 0.35, high := 1.6) -> void:
	var q: Array = copies[name]
	var o: Vector3 = q[1]
	var space := tree.root.get_world_3d().direct_space_state
	var box: Array = load("res://scripts/perf.gd").INSIDE[q[0]]
	var spots := []
	var x: float = box[0] + 0.2
	while x < box[1] - 0.2:
		var z: float = box[2] + 0.2
		while z < box[3] - 0.2:
			for y in [2.2, 1.8, 1.45, 1.1, 0.75, 0.4]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(x, y, z), o + Vector3(x, y - 0.42, z)))
				if not hit.is_empty() and hit["normal"].y > 0.99 and hit["position"].y - o.y >= low and hit["position"].y - o.y < high:
					spots.append(Vector3(x, hit["position"].y - o.y, z))
			z += 0.12
		x += 0.12
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name)
	for i in range(spots.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var t: Vector3 = spots[i]
		spots[i] = spots[j]
		spots[j] = t
	var done := 0
	for at: Vector3 in spots:
		if done >= many:
			break
		var id: String = ids[done % ids.size()]
		var s := size_of(id)
		var yaw := 0.0
		if absf(at.x) / box[1] > absf(at.z) / box[3]:
			yaw = 270.0 if at.x > 0.0 else 90.0
			s = Vector3(s.z, s.y, s.x)
		elif at.z > 0.0:
			yaw = 180.0
		if q[5].any(func(v): return v.distance_to(Vector2(at.x, at.z)) < 0.6):
			continue
		var flat := true
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var c := o + at + Vector3(d.x * s.x * 0.46, 0.1, d.y * s.z * 0.46)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(c, c - Vector3(0, 0.2, 0)))
			flat = flat and not hit.is_empty() and absf(hit["position"].y - o.y - at.y) < 0.012
		var shape := BoxShape3D.new()
		shape.size = Vector3(s.x + 0.04, s.y + 0.04, s.z + 0.04)
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = shape
		room.transform = Transform3D(Basis.IDENTITY, o + at + Vector3(0, s.y * 0.5 + 0.04, 0))
		if not flat or not space.intersect_shape(room, 1).is_empty():
			continue
		q[5].append(Vector2(at.x, at.z))
		var w := Vector2(q[2], q[3]) + Vector2(at.x, at.z).rotated(-deg_to_rad(q[4]))
		prop(id, w.x, w.y, fposmod(yaw + q[4], 360.0), snappedf(at.y, 0.01))
		done += 1
	if done < many:
		said.append("only %d of %d goods fit in %s" % [done, many, name])


func size_of(id: String) -> Vector3:
	var t: Dictionary = PropLib.TYPES.get(id, {})
	if t.has("size"):
		return t["size"]
	if t.get("shape") in ["cylinder", "sphere"]:
		return Vector3(t["radius"] * 2.0, t.get("height", t["radius"] * 2.0), t["radius"] * 2.0)
	return Models.size(id)


func light(x: float, y: float, z: float, color := "#ffd9a0", reach := 9.0, energy := 1.6, always := true) -> void:
	pieces.append({"type": "light", "pos": _at(x, y, z), "color": color, "range": reach, "energy": energy, "always": always})


func fx(kind: String, x: float, y: float, z: float, more := {}) -> void:
	var p := {"type": "effect", "kind": kind, "pos": _at(x, y, z)}
	p.merge(more)
	pieces.append(p)


# Ice, water, bouncy pads, blocks, the shrine: any other piece as the map stores it.
func other(p: Dictionary) -> void:
	pieces.append(p)


# The map's shrine, the one place to swap skills mid-round. Every map the game comes with has one (Dec 25): save() complains without
# it. Put it down last. y is the floor's top there; it wants open floor on all sides, in easy reach of both starts.
# `beside`: the one thing it may stand up against (a pond is spoken for as a box, its bank with it).
func shrine(x: float, z: float, y: float, beside := "") -> void:
	for i in 24:   # (it is round, 1.75 m to its rim)
		var p := Vector2(x, z) + Vector2.from_angle(TAU * i / 24.0) * 1.9
		var near := taken.filter(func(t: Array) -> bool: return t[3] != beside and _off(t, p) <= 0.0)
		if not near.is_empty() or not edge.within(p.x, p.y, 0.6):
			said.append("the shrine at %.1f, %.1f runs into %s" % [x, z, "the edge" if near.is_empty() else str(near[0][3])])
			break
	take(x, z, 4.4, 4.4, 0.0, "the shrine")
	pieces.append({"type": "shrine", "pos": _at(x, y, z), "rot": _yaw_vec(0.0)})


func starts(angel: Vector2, demon: Vector2) -> void:
	for e: Array in [["angel_spawn", angel], ["demon_spawn", demon]]:
		pieces.append({"type": e[0], "pos": _at(e[1].x, floor_at(e[1].x, e[1].y) + 0.12, e[1].y)})
		take(e[1].x, e[1].y, 5.0, 5.0, 0.0, e[0])


# Cleans it as the game would, says what is wrong, and writes it. Default: tools/previews/<file>.json (not in git).
func save(file: String) -> void:
	var out := "res://tools/previews/%s.json" % file
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a == "--ship" and not file.ends_with("_lit"):   # (the finished map, as the game ships it)
			out = "res://maps/%s.json" % file
	map["pieces"] = pieces
	if not pieces.any(func(p: Dictionary) -> bool: return p["type"] == "shrine"):
		said.append("no shrine: every map the game comes with has one")
	if finished:
		for p: Dictionary in pieces:
			if p["type"] != "prop":
				p["locked"] = true   # (nobody drags a house along by accident in Creative; the loose props stay loose)
	var c: Dictionary = MapData.clean(map)
	if c["pieces"].size() != pieces.size():
		said.append("the game threw away %d of %d pieces" % [pieces.size() - c["pieces"].size(), pieces.size()])
	if MapData.clean(c) != c:
		said.append("cleaning it twice changes it")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(MapData.to_text(c))
	f.close()
	var n := {}
	for p: Dictionary in c["pieces"]:
		n[p["type"]] = int(n.get(p["type"], 0)) + 1
	print("wrote %s, %d m across: %s" % [out, roundi(float(map["size"]) * 2.0), n])
	for s: String in said:
		print("  ! " + s)
	print("%d things to look at" % said.size())
