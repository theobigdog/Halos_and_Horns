# Two DIFFERENT pieces of a map with a face of each in one plane: they fight over every pixel and flicker ("a seam where two
# textures overlap and there is bad flicker"). test_faces.gd looks at one piece by itself; this looks at whole maps, every
# drawn face of every piece against those of its neighbors.
#   godot --headless -s res://tests/test_map_faces.gd [-- --maps=undercroft,last_call --file=C:/some/map.json --all --spots=C:/some/spots.json]
# (--spots writes down what it found for tools/new_maps/view.gd --spots, which draws each place and tells whether it really flickers)
# Found: faces that look the same way, less than NEAR apart, overlapping by more than SMALL, with open air in front of them
# (rays against what is drawn) inside the map's edge, and that air joined to where the props and spawns are (not up in the closed rock
# over The Undercroft's vaults). --all also prints what nobody can see.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const NEAR := 0.0012         # m between two planes that still fight
const SMALL := 0.004         # m2 of overlap worth a word
const PLATE := 0.004         # m2: a flat bit of a mesh smaller than this is left out
const AIR := 0.45            # m of open air somewhere in front, or nobody can look at it
const CELL := 0.5            # m: how finely the air is felt out
const DRAWN := 1 << 29       # (a collision layer of this check's own)
# What is left on purpose, by map: [one piece, the other, why].
const KNOWN := {   # map -> [one piece (its material), the other, why it is left: looked at up close, Dec 26]
	"cloud_nine": [["building garden_wall *", "building garden_*", "one plain ivory, both of them"]],
	"day_care": [["building dc_wall * (m_paint)", "building dc_wall * (m_paint)", "the walls' tops where they meet, one paint, up over the ceiling"]],
	"restless_acre": [["*halloween/fence*(Stone)", "*halloween/fence_pillar*(Stone)", "one stone, painted alike where they meet"]],
	"undercroft": [["block  #10*", "*dungeon/wall*", "the rock over the rooms against the caps of their walls: over the ceilings"]],
	"well_done": [["building wd_* (XSteel)", "building wd_wall * (XSteel)", "the shelves' ends where they meet in a corner: one dark steel"],
			["building wd_ceiling * (XSteel)", "building wd_wall * (WFrost)", "1 cm of wall under the cold room's ceiling, in the dark"],
			["block  #194 *", "block  #195 *", "two beams of one dark wood"]],
}

var main: Node
var fails := 0
var show_all := false
var near := NEAR             # (test_own_faces.gd asks for less)
var slack := 0.0             # m: how far apart the triangles of one flat bit may lie; more than 0: each two are measured where they meet
var _spots := []
var _spots_file := ""
var _asked := {}            # each known spot -> was it found? (over all maps every one must be: a test that sees less finds fewer first)
var _ways: Array[Vector3] = []
var _solids := {}            # mesh -> [its shape, its triangles]
var _faces := {}             # body -> its mesh's triangles
var _air := {}               # a cell of the map's air -> true: joined to where players get about; false: shut off from it
var _plates := {}            # mesh -> its flat bits: [normal, distance, corners of its triangles, looks from both sides, material]


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	for x in [-1.0, -0.4, 0.3, 1.0]:
		for y in [-1.0, -0.35, 0.4, 1.0]:
			for z in [-1.0, -0.3, 0.45, 1.0]:
				if maxf(absf(x), maxf(absf(y), absf(z))) > 0.9:
					_ways.append(Vector3(x, y, z).normalized())
	_go.call_deferred()


func _go() -> void:
	var maps := Array(MapData.BUILT_IN)
	var whole := maps.size()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			var want := a.substr(7).split(",")
			maps = maps.filter(func(p: String) -> bool: return p.get_file().get_basename() in want)
		elif a.begins_with("--file="):
			maps = [a.substr(7)]
		elif a == "--all":
			show_all = true
		elif a.begins_with("--spots="):
			_spots_file = a.substr(8)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.world_root == null or main.player == null or not main._settings_loaded:
		await process_frame
	_planted()
	for path: String in maps:
		await _look_over(path)
	_drop_solid()
	if maps.size() == whole:
		for k: String in _asked:
			check(_asked[k], "a known spot is still found: %s" % k)
	if _spots_file != "":
		FileAccess.open(_spots_file, FileAccess.WRITE).store_string(JSON.stringify(_spots, " "))
	print("ALL PASSED" if fails == 0 else "FAILED")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if fails > 0 else 0)


# (tests/test_own_faces.gd looks at each piece by itself with the same sums: these are what it does otherwise)
func _known(map: String) -> Array:
	return KNOWN.get(map, [])


func _wanted(_piece: Node3D) -> bool:
	return true


func _apart(a: Array, b: Array) -> bool:   # [piece, normal, distance, box, corners, looks]
	return a[0] != b[0]


func _planted() -> void:
	pass


func _said() -> String:
	return "no two pieces share a plane where it can be seen"


func _look_over(path: String) -> void:
	var t0 := Time.get_ticks_msec()
	var m: Dictionary = MapData.load_file(path) if path.begins_with("res://") else MapData.clean(JSON.parse_string(FileAccess.get_file_as_string(path)))
	await main.load_map(m, path)
	for i in 3:
		await physics_frame
	var t1 := Time.get_ticks_msec()
	var found := pairs(main.world_root)
	_draw_solid(main.world_root)
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = main.get_viewport().find_world_3d().direct_space_state
	_air.clear()
	for p: Dictionary in main.map_data["pieces"]:
		if p["type"] in ["prop", "portal", "angel_spawn", "demon_spawn"]:
			_air[_cell(MapData.vec(p["pos"]) + Vector3(0, 1.0, 0))] = true
	var name := path.get_file().get_basename()
	var bad := 0
	var hidden := 0
	var known := 0
	found.sort_custom(func(a, b): return a["area"] > b["area"])
	for f: Dictionary in found:
		var a := _label(f["a"])
		var b := _label(f["b"])
		var seen := false
		for p: Vector3 in f["at"]:
			if main.EDGE.within(p.x, p.z, -0.6) and p.y > (0.1 if f["n"].y < -0.9 else -0.05) and _in_the_open(space, p, f["n"]):
				seen = true
				f["where"] = p
				break
		if not seen:
			hidden += 1
			if not show_all:
				continue
		var why := ""
		for k: Array in _known(name):
			_asked.get_or_add(str(k), false)
			var one := "%s (%s)" % [a, f["ma"]]
			var two := "%s (%s)" % [b, f["mb"]]
			if (one.match(k[0]) and two.match(k[1])) or (two.match(k[0]) and one.match(k[1])):
				why = k[2]
				if seen:
					_asked[str(k)] = true
		if seen and why == "":
			bad += 1
		elif seen:
			known += 1
		var w: Vector3 = f.get("where", f["at"][0])
		_spots.append({"map": name, "at": [w.x, w.y, w.z], "n": [f["n"].x, f["n"].y, f["n"].z], "cm2": f["area"] * 10000.0, "mm": f["gap"] * 1000.0, "seen": seen, "why": why,
				"a": a, "b": b, "ma": f["ma"], "mb": f["mb"], "way": [f.get("way", f["n"]).x, f.get("way", f["n"]).y, f.get("way", f["n"]).z]})
		print("  %s %s: %.0f cm2 facing %s at %s: %s (%s) | %s (%s), %.2f mm apart%s" % ["FLICKER" if seen and why == "" else "known" if seen else "unseen", name, f["area"] * 10000.0,
				f["n"].snapped(Vector3.ONE * 0.01), f.get("where", f["at"][0]).snapped(Vector3.ONE * 0.01), a, f["ma"], b, f["mb"], f["gap"] * 1000.0, "" if why == "" else " [%s]" % why])
	check(bad == 0, "%s: %s (%d do; %d known, %d out of sight; built in %.1f s, looked over in %.1f s)" % [name, _said(), bad, known, hidden,
			(t1 - t0) / 1000.0, (Time.get_ticks_msec() - t1) / 1000.0])


# Which piece of the map a node is: by where it stands.
func _label(n: Node3D) -> String:
	for p: Dictionary in main.map_data["pieces"]:
		if MapData.vec(p["pos"]).distance_to(n.position) < 0.001 and p["type"] in ["block", "cylinder", "ground", "building", "model", "shrine", "sidewalk", "ice", "window", "bouncy", "water"]:
			var id := str(p.get("kind", p.get("model", "")))
			if p["type"] == "ground":
				id = main.GroundBlock.KINDS.keys()[int(p.get("look", 0))]
			return "%s %s #%d at %s" % [p["type"], id, main.map_data["pieces"].find(p), n.position.snapped(Vector3.ONE * 0.01)]
	return "%s at %s" % [n.name, n.position.snapped(Vector3.ONE * 0.01)]


# Can anybody look at that spot? Rays from just in front of it against everything as it is DRAWN: seen when some way out of there is open for
# AIR or more. A ray that meets the back of a face first has started inside something (two walls' bricks where the houses touch).
func _in_the_open(space: PhysicsDirectSpaceState3D, p: Vector3, n: Vector3) -> bool:
	var o := p + n * 0.006
	var open := 0
	var inside := 0
	var free := Vector3.INF     # (a spot in the air in front of it)
	for d: Vector3 in _ways:
		if d.dot(n) < 0.15:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 60.0, DRAWN))
		if hit.is_empty():
			open += 1
			free = o + d * CELL
			continue
		var f: PackedVector3Array = _faces[hit["rid"]]
		var i: int = hit["face_index"] * 3
		var xf: Transform3D = PhysicsServer3D.body_get_state(hit["rid"], PhysicsServer3D.BODY_STATE_TRANSFORM) * PhysicsServer3D.body_get_shape_transform(hit["rid"], hit["shape"])
		var a := xf * f[i]
		var front := (xf * f[i + 2] - a).cross(xf * f[i + 1] - a)
		if front.dot(d) > 0.0:
			inside += 1
		elif o.distance_to(hit["position"]) > AIR:
			open += 1
			if not free.is_finite():
				free = o + d * AIR * 0.7
	return open > 1 and inside <= open / 2 and _joined(space, free)


func _cell(p: Vector3) -> Vector3i:
	return Vector3i((p / CELL).round())


func _clear(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, DRAWN)).is_empty()


# Is that bit of air joined to where players get about? From cell to cell, those nearest to the map's middle first, until one that is known.
func _joined(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var first := _cell(p)
	var todo := {}              # how far from the middle -> cells
	var been := {}
	var steps: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, -1, 0), Vector3i(0, 1, 0)]
	for s: Vector3i in [Vector3i.ZERO] + steps:
		if _clear(space, p, Vector3(first + s) * CELL):
			todo.get_or_add(0, []).append(first + s)
			been[first + s] = true
	var is_open := false
	while not todo.is_empty() and not is_open:
		var near: int = todo.keys().min()
		var c: Vector3i = todo[near].pop_back()
		if todo[near].is_empty():
			todo.erase(near)
		if _air.has(c):
			is_open = _air[c]
			break
		var at := Vector3(c) * CELL
		for s: Vector3i in steps:
			var to := c + s
			var there := Vector3(to) * CELL
			if been.has(to) or there.y < -0.1 or there.y > float(main.map_data["ceiling"]) + 1.0 or not main.EDGE.within(there.x, there.z, 0.0) or not _clear(space, at, there):
				continue
			been[to] = true
			todo.get_or_add(int(there.length()), []).append(to)
	for c: Vector3i in been:
		if not _air.has(c):
			_air[c] = is_open
	return is_open


# Everything the map draws, as something rays can feel (on a layer nothing else is on). One shape a mesh.
func _draw_solid(world: Node3D) -> void:
	_drop_solid()
	var space := world.get_world_3d().space
	var doors := get_nodes_in_group("door")   # (they open)
	for g: GeometryInstance3D in world.find_children("*", "GeometryInstance3D", true, false):
		if doors.any(func(d: Node) -> bool: return d.is_ancestor_of(g)):
			continue
		if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var mesh: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null
		if mesh == null or _see_through(g, mesh):
			continue
		if not _solids.has(mesh):
			var faces := mesh.get_faces()
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(faces)
			_solids[mesh] = [shape, faces]
		if (_solids[mesh][1] as PackedVector3Array).is_empty():
			continue
		var at: Array = [Transform3D.IDENTITY]
		if g is MultiMeshInstance3D:
			at = _places(g)
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_set_collision_layer(body, DRAWN)
		PhysicsServer3D.body_set_collision_mask(body, 0)
		for xf: Transform3D in at:
			PhysicsServer3D.body_add_shape(body, _solids[mesh][0].get_rid(), g.global_transform * xf)
		PhysicsServer3D.body_set_space(body, space)
		_faces[body] = _solids[mesh][1]


func _drop_solid() -> void:
	for body: RID in _faces:
		PhysicsServer3D.free_rid(body)
	_faces.clear()


func _see_through(g: GeometryInstance3D, mesh: Mesh) -> bool:
	var m: Material = g.material_override if g.material_override != null else mesh.surface_get_material(0) if mesh.get_surface_count() > 0 else null
	if m is ShaderMaterial and m.shader != null:
		return m.shader.code.contains("blend_add") or m.shader.code.contains("depth_draw_never")
	return m is BaseMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA


# Where a MultiMesh's copies stand. Without a window it forgets them, unless its maker wrote them down (a row of tiles or walls: models.gd);
# those that did not are small stuff (leaves, blades, smoke), and left out.
func _places(g: MultiMeshInstance3D) -> Array:
	return g.get_meta("spots", [])


# --- the sums

# Every two children of `world` with a face each in one plane: [{a, b, n, at: [spots], area, gap, ma, mb}]
func pairs(world: Node3D) -> Array:
	var buckets := {}
	var who := 0
	for c in world.get_children():
		if not c is Node3D or not (c as Node3D).visible or str(c.name).begins_with("MapBarrier") or not _wanted(c):   # (the honeycomb at the map's edge: see-through)
			continue
		who += 1
		var nodes: Array = [c] if c is GeometryInstance3D else []
		nodes.append_array(c.find_children("*", "GeometryInstance3D", true, false))
		for g: GeometryInstance3D in nodes:
			if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				continue
			if g is MeshInstance3D and g.mesh != null:
				for bit: Array in _bits(g.mesh):
					_put(buckets, c, g, g.global_transform, bit)
			elif g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh != null and g.multimesh.transform_format == MultiMesh.TRANSFORM_3D:
				var mm: MultiMesh = g.multimesh
				var bits := _bits(mm.mesh)
				if bits.is_empty():
					continue
				for xf: Transform3D in _places(g):
					for bit: Array in bits:
						_put(buckets, c, g, g.global_transform * xf, bit)
	var out := {}
	for key: Vector4i in buckets:
		var mine: Array = buckets[key]
		var up: Array = buckets.get(Vector4i(key.x, key.y, key.z, key.w + 1), [])
		mine.sort_custom(func(a, b): return a[3].position.x < b[3].position.x)
		for i in mine.size():
			var a: Array = mine[i]
			var far: float = a[3].end.x
			for j in range(i + 1, mine.size()):
				var b: Array = mine[j]
				if b[3].position.x > far:
					break
				_meet(out, a, b)
			for b: Array in up:
				_meet(out, a, b)
	return out.values().filter(func(f: Dictionary) -> bool: return f["area"] > SMALL)


# A flat bit where it stands on the map, by its plane: [node, normal, distance, its box, corners, material's name]
func _put(buckets: Dictionary, c: Node3D, g: GeometryInstance3D, xf: Transform3D, bit: Array) -> void:
	var tris := PackedVector3Array()
	tris.resize(bit[2].size())
	var box := AABB(xf * (bit[2][0] as Vector3), Vector3.ZERO)
	for i in bit[2].size():
		tris[i] = xf * (bit[2][i] as Vector3)
		box = box.expand(tris[i])
	var tips := PackedVector3Array()   # (each triangle's own normal, from the mesh's numbers: far from the map's middle a thin one's comes out crooked)
	if slack > 0.0:
		for i in range(0, bit[2].size(), 3):
			tips.append((xf.basis.inverse().transposed() * (bit[2][i + 2] - bit[2][i]).cross(bit[2][i + 1] - bit[2][i])).normalized())
	if box.end.y < -0.03:
		return   # (under the floor)
	var n: Vector3 = (xf.basis.inverse().transposed() * (bit[0] as Vector3)).normalized()
	var mat := _mat(g, bit)
	if mat == "-":
		return
	for side: float in ([1.0, -1.0] if bit[3] else [1.0]):
		var nn := n * side
		var d := nn.dot(tris[0])
		var key := Vector4i(roundi(nn.x * 60.0), roundi(nn.y * 60.0), roundi(nn.z * 60.0), floori(d / 0.002))
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append([c, nn, d, box.grow(0.0005), tris, mat, tips])


func _mat(g: GeometryInstance3D, bit: Array) -> String:
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D:
		m = (g as MeshInstance3D).get_surface_override_material(bit[4])
	if m == null:
		m = bit[5]
	if m is ShaderMaterial and m.shader != null and m.shader.code.contains("blend_add"):
		return "-"
	var word := str(g.name)
	if m is BaseMaterial3D:
		word += " %s" % (m.albedo_texture.resource_path.get_file() if m.albedo_texture != null else "#" + m.albedo_color.to_html(false))
	return word


func _meet(out: Dictionary, a: Array, b: Array) -> void:
	if not _apart(a, b) or absf(a[2] - b[2]) > near + slack or a[1].dot(b[1]) < 0.99995 or not a[3].intersects(b[3]):
		return
	var n: Vector3 = a[1]
	var ax := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var ay := n.cross(ax)
	var flat := func(t: PackedVector3Array, tips: PackedVector3Array) -> Array:
		var r := []
		for i in range(0, t.size(), 3):
			var q := PackedVector2Array([Vector2(t[i].dot(ax), t[i].dot(ay)), Vector2(t[i + 1].dot(ax), t[i + 1].dot(ay)), Vector2(t[i + 2].dot(ax), t[i + 2].dot(ay))])
			r.append([q, Rect2(q[0], Vector2.ZERO).expand(q[1]).expand(q[2]), t[i], n if tips.is_empty() else tips[i / 3]])
		return r
	var qa: Array = flat.call(a[4], a[6])
	var qb: Array = flat.call(b[4], b[6])
	var id := [a[0].get_instance_id(), b[0].get_instance_id()]
	id.sort()
	id.append(n.snapped(Vector3.ONE * 0.1))
	id.append(snappedf(a[2], 0.01))
	for x: Array in qa:
		for y: Array in qb:
			if not (x[1] as Rect2).intersects(y[1]):
				continue
			for poly: PackedVector2Array in Geometry2D.intersect_polygons(x[0], y[0]):
				var area := 0.0
				var mid := Vector2.ZERO
				for k in poly.size():
					area += poly[k].cross(poly[(k + 1) % poly.size()]) * 0.5
					mid += poly[k]
				area = absf(area)
				if area < 0.0001:
					continue
				mid /= poly.size()
				var gap := absf(a[2] - b[2])
				if slack > 0.0:
					var foot := ax * mid.x + ay * mid.y   # (from here along n to the one, and to the other)
					gap = absf((x[3] as Vector3).dot(x[2] - foot) / (x[3] as Vector3).dot(n) - (y[3] as Vector3).dot(y[2] - foot) / (y[3] as Vector3).dot(n))
					if gap > near:
						continue
				if not out.has(id):
					out[id] = {"a": a[0], "b": b[0], "n": n, "at": [], "area": 0.0, "gap": gap, "ma": a[5], "mb": b[5]}
				out[id]["area"] += area
				if out[id]["at"].size() < 24:
					out[id]["at"].append(ax * mid.x + ay * mid.y + n * a[2])


# The flat bits of a mesh, once per mesh.
func _bits(mesh: Mesh) -> Array:
	if _plates.has(mesh):
		return _plates[mesh]
	var out := []
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var mat := mesh.surface_get_material(s)
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix = arr[Mesh.ARRAY_INDEX]
		if ix == null or (ix as PackedInt32Array).is_empty():
			ix = PackedInt32Array(range(v.size()))
		var by := {}
		for t in range(0, ix.size() - 2, 3):
			var p := v[ix[t]]
			var q := v[ix[t + 1]]
			var r := v[ix[t + 2]]
			var n := (r - p).cross(q - p)
			var two := n.length()
			if two < 0.00004:
				continue
			n /= two
			var key := Vector4i(roundi(n.x * 200.0), roundi(n.y * 200.0), roundi(n.z * 200.0), roundi(n.dot(p) * 2000.0))
			if not by.has(key):
				by[key] = [n, 0.0, PackedVector3Array()]
			by[key][1] += two * 0.5
			by[key][2].append_array([p, q, r])
		var two_sided: bool = mat is BaseMaterial3D and mat.cull_mode == BaseMaterial3D.CULL_DISABLED
		for key in by:
			if by[key][1] >= PLATE:
				out.append([by[key][0], 0.0, by[key][2], two_sided, s, mat])
	_plates[mesh] = out
	return out
