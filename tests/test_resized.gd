# Pieces put together from separate parts, made small, big and stretched in Creative: they must stay together.
#   godot --headless -s res://tests/test_resized.gd
# (Dec 23: the crate's lid came apart when it was resized. Its boards never touched the battens under them: a gap nobody
# saw at life size, a hand wide on a lid made into a stage. The same went for the boards of the crates, the ledges of the dungeon's
# doors, the treads of the stepladder: boxes drawn with n = 1, see KitchenParts.sb.)
# Each piece is placed and resized with the mouse, as a player does it; then its drawn triangles are sorted into parts (what shares
# a corner is one part), and every part must reach another one, all of them hanging together.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")

const NEAR := 0.0003   # what still counts as touching, meters on the map
const BIG := 20.0      # looked at as if life size were this much bigger: the engine's geometry helpers skip tiny triangles
# the lid as in the note (a stage: 6 times as thick), half size, the largest there is, and thin and wide
const SIZES := [Vector3(2.4, 6.0, 2.4), Vector3.ONE * 0.5, Vector3.ONE * 10.0, Vector3(10.0, 0.5, 1.0)]
const PIECES := ["model:restaurant/crate_lid", "model:dungeon/wall_door", "model:dungeon/wall_door_double", "model:dungeon/wall_cell_door",
		"model:dungeon/wall_doorway", "model:dungeon/keyring_hanging", "model:dungeon/ladder_iron", "model:medieval/ladder_wall",
		"model:medieval/ladder_step", "prop:restaurant/crate", "prop:restaurant/crate_carrots"]

var main: Node
var ed
var failures := 0


func _initialize() -> void:
	seed(20261223)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# Resized with the mouse: T, then a pull to the right, one axis at a time (a prop grows evenly).
func pull(i: int, to: Vector3) -> void:
	for a in ([""] if ed.map["pieces"][i]["type"] == "prop" else ["x", "y", "z"]):
		ed.select(i)
		ed.begin("scale")
		if a != "":
			ed.set_axis(a)
		var k: float = to["xyz".find(a)] if a != "" else to.x
		ed.drag_update(Vector3.ZERO, Vector3.DOWN, ed._drag_mouse + Vector2((k - 1.0) / 0.006, 0.0))
		ed._end_drag(true)


func triangles(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is Node3D:
		if not (n as Node3D).visible:
			return
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append_array(xf * (n as MeshInstance3D).mesh.get_faces())
	for c in n.get_children():
		triangles(c, xf, out)


func top_of(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]
		i = up[i]
	return i


# Do two triangles come within `near` of each other?
func meet(a: Array, b: Array, near: float) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var s: Array = pair[0]
		var t: Array = pair[1]
		var out: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
		if out.length_squared() < 1e-16:
			continue
		out = out.normalized() * near
		for i in 3:   # (an edge through the other's face, its ends drawn out a little; then a corner lying on it)
			var along: Vector3 = (s[(i + 1) % 3] - s[i]).normalized() * near
			if Geometry3D.segment_intersects_triangle(s[i] - along, s[(i + 1) % 3] + along, t[0], t[1], t[2]) != null \
					or Geometry3D.segment_intersects_triangle(s[i] - out, s[i] + out, t[0], t[1], t[2]) != null:
				return true
	for i in 3:
		for j in 3:
			var ends := Geometry3D.get_closest_points_between_segments(a[i], a[(i + 1) % 3], b[j], b[(j + 1) % 3])
			if ends[0].distance_to(ends[1]) <= near:
				return true
	return false


# How many lots of parts there are that don't reach each other (1: it holds together), and how many parts there are.
func lots_in(node: Node3D, size: Vector3) -> Array:
	var zoom := BIG / minf(size.x, minf(size.y, size.z))
	var near := NEAR * zoom
	var weld := 0.00002 * BIG
	var tri := PackedVector3Array()
	triangles(node, Transform3D(Basis.from_scale(Vector3.ONE * zoom), Vector3.ZERO), tri)
	var n := tri.size() / 3
	var up := PackedInt32Array(range(n))
	var at := {}
	for i in tri.size():
		var key := Vector3i((tri[i] / weld).round())
		if at.has(key):
			up[top_of(up, i / 3)] = top_of(up, at[key])
		else:
			at[key] = i / 3
	var found := {}   # a part -> [its box, its triangles as [corners, box]]
	for i in n:
		var one := [tri[i * 3], tri[i * 3 + 1], tri[i * 3 + 2]]
		var box := AABB(one[0], Vector3.ZERO).expand(one[1]).expand(one[2]).grow(near * 0.5)
		var part: Array = found.get_or_add(top_of(up, i), [box, []])
		part[0] = (part[0] as AABB).merge(box)
		part[1].append([one, box])
	var parts: Array = found.values()
	var lot := PackedInt32Array(range(parts.size()))
	for i in parts.size():
		for j in i:
			if top_of(lot, i) == top_of(lot, j) or not (parts[i][0] as AABB).intersects(parts[j][0]):
				continue
			var both := (parts[i][0] as AABB).intersection(parts[j][0])
			var mine: Array = parts[i][1].filter(func(t: Array) -> bool: return both.intersects(t[1]))
			var its: Array = parts[j][1].filter(func(t: Array) -> bool: return both.intersects(t[1]))
			if mine.any(func(t: Array) -> bool: return its.any(func(u: Array) -> bool: return (t[1] as AABB).intersects(u[1]) and meet(t[0], u[0], near))):
				lot[top_of(lot, i)] = top_of(lot, j)
	var lots := {}
	for i in parts.size():
		lots[top_of(lot, i)] = true
	return [lots.size(), parts.size()]


# The volleyball pieces are made again at their size instead of being stretched: pulled with the mouse, taken back, and kept in the
# saved map (what they are like at a size: test_volley.gd).
func _made_anew() -> void:
	var want := Vector3(1.5, 1.2, 0.7)
	for kind: String in HollowBuildings.VolleyNet.KINDS.keys() + HollowBuildings.NetCourts.KINDS.keys() + HollowBuildings.HotTub.KINDS.keys():   # (and the courts and the hot tub: Dec 25)
		var i: int = ed.place("building:" + kind, Vector3.ZERO)
		ed.placing = ""
		pull(i, want)
		await process_frame
		var p: Dictionary = ed.map["pieces"][i]
		var got := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
		var fit: Node3D = ed.nodes[i].find_child("Fit", true, false)
		var drawn := fit.global_transform.basis.get_scale() if fit else Vector3.ZERO
		check(got.is_equal_approx(want) and drawn.is_equal_approx(Vector3.ONE), "%s: pulled with the mouse to %s, and made anew at that size (its parts drawn at %s)" % [kind, got, drawn])
		var saved: Dictionary = MapData.clean(JSON.parse_string(JSON.stringify(ed.map)))["pieces"][i]
		check(saved.has("size") and MapData.vec(saved["size"]).is_equal_approx(want), "...a saved map keeps the size (%s)" % [saved.get("size")])
		for n in 3:
			ed.undo()
		await process_frame
		p = ed.map["pieces"][i]
		fit = ed.nodes[i].find_child("Fit", true, false)
		check((not p.has("size") or MapData.vec(p["size"]).is_equal_approx(Vector3.ONE)) and fit == null, "...and undo gives back the one it was (%s)" % [p.get("size", "no size")])
		ed.select(i)
		ed.delete_selected()


func _run() -> void:
	for f in 5:
		await physics_frame
	main.open_editor()
	for f in 5:
		await physics_frame
	ed = main.editor
	ed.enter(MapData.clean({"name": "Sizes", "pieces": []}))
	ed.set_size_in_meters(false)   # (whole steps of the scale, not of the grid)
	for kind: String in PIECES:
		var said := []
		var ok := true
		for size: Vector3 in SIZES:
			if kind.begins_with("prop:") and size.x != size.y:
				continue
			if kind.begins_with("prop:"):
				size = size.min(Vector3.ONE * 4.0)
			var i: int = ed.place(kind, Vector3.ZERO)
			ed.placing = ""
			pull(i, size)
			var p: Dictionary = ed.map["pieces"][i]
			var got := MapData.vec(p["size"]) if p.has("size") else Vector3.ONE * float(p.get("scale", 1.0))
			var res := lots_in(ed.nodes[i], got)
			ok = ok and got.is_equal_approx(size) and res[0] == 1 and res[1] > 1
			said.append("%s: %s" % [" x ".join([got.x, got.y, got.z].map(func(v: float) -> String: return str(snappedf(v, 0.01)))), "whole" if res[0] == 1 else "in %d" % res[0]])
			ed.select(i)
			ed.delete_selected()
		check(ok, "%s holds together at every size (%s)" % [kind, "; ".join(said)])
	await _made_anew()
	print("%d failure(s)" % failures)
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)
