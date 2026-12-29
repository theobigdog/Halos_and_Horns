# What the Angel School's steps and the cloud houses' clouds look like against what one stands on (Dec 28). Run:
#   godot --headless --fixed-fps 60 -s res://tests/test_steps_and_clouds.gd
# Every tread of the school is drawn as its riser is: one stone, not flags on top of dressed blocks. And the skin of a house's cloud lies on the
# solids under it wherever somebody can stand, so nobody sinks in out of sight; it is one cloud on every graphics setting. The banks round the
# Pearly Gates too, all four looks, and those leave the way through the gate, its open leaves and the desk free.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const School = preload("res://scripts/classroom.gd")
const Clouds = preload("res://scripts/cloud_houses.gd")
const Gates = preload("res://scripts/pearly_checkpoint.gd")
const Graphics = preload("res://scripts/graphics.gd")
const G := 0.1     # m between the places looked at
const N := 200     # that many each way

var fails := 0
var passes := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_steps()
	for kind: String in Clouds.KINDS:
		_cloud(kind, 0, Clouds.puffs_of(kind, Clouds.rng_of(kind)))
	for look in Gates.LOOKS.size():
		_cloud("pearly_gates", look, Gates.puffs_of(look))
	print("ALL PASSED (%d)" % passes if fails == 0 else "%d FAILED, %d passed" % [fails, passes])
	quit(1 if fails > 0 else 0)


# What a line of sight meets first: [how far, the look (`mode`) of what it is drawn with].
static func _seen(node: Node3D, from: Vector3, way: Vector3) -> Array:
	var best := [INF, -1]
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var to: Transform3D = Transform3D.IDENTITY
		var up: Node = mi
		while up != node:
			to = (up as Node3D).transform * to
			up = up.get_parent()
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(s)
			var arr := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
			for t in range(0, ids.size(), 3):
				var hit = Geometry3D.ray_intersects_triangle(from, way, to * vs[ids[t]], to * vs[ids[t + 1]], to * vs[ids[t + 2]])
				if hit != null and from.distance_to(hit) < best[0]:
					best = [from.distance_to(hit), int(mat.get_shader_parameter("mode")) if mat is ShaderMaterial and mat.get_shader_parameter("mode") != null else -1]
	return best


func _steps() -> void:
	var hw := School.W * 0.5
	var hd := School.D * 0.5
	var school: Node3D = HB.make("classroom", 0)
	# [which flight, a place at the podium's edge over it, which way it goes down]
	for f: Array in [["front", Vector3(0.0, 0.0, hd), Vector3.BACK], ["side", Vector3(hw, 0.0, School.DOOR_SIDE[0]), Vector3.RIGHT],
			["back", Vector3(School.DOOR_BACK[0], 0.0, -hd), Vector3.FORWARD]]:
		var treads := []
		var risers := []
		for far: float in [0.17, 0.50]:
			treads.append(_seen(school, f[1] + f[2] * far + Vector3.UP * 0.6, Vector3.DOWN)[1])
		for y: float in [0.05, 0.15]:
			risers.append(_seen(school, f[1] + f[2] * 1.5 + Vector3.UP * y, -f[2])[1])
		check(treads == [HB.STEP, HB.STEP] and risers == [HB.STEP, HB.STEP], "the school's %s steps are one stone, treads %s as risers %s" % [f[0], treads, risers])
	var edge: int = _seen(school, Vector3(0.0, 0.25, hd + 1.5), Vector3.FORWARD)[1]
	check(edge == HB.STEP, "...and so is the last riser at the front, the podium's own edge (%d)" % edge)
	school.free()


# The highest of these triangles over every place of a square, G apart.
static func _tops(tris: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(N * N)
	out.fill(-9.0)
	var half := N * G * 0.5
	for t in range(0, tris.size(), 3):
		var a := tris[t]
		var b := tris[t + 1]
		var c := tris[t + 2]
		var a2 := Vector2(a.x, a.z)
		var b2 := Vector2(b.x, b.z)
		var c2 := Vector2(c.x, c.z)
		var whole := (b2 - a2).cross(c2 - a2)
		if absf(whole) < 1e-9:
			continue
		for iz in range(ceili((minf(a.z, minf(b.z, c.z)) + half) / G), floori((maxf(a.z, maxf(b.z, c.z)) + half) / G) + 1):
			for ix in range(ceili((minf(a.x, minf(b.x, c.x)) + half) / G), floori((maxf(a.x, maxf(b.x, c.x)) + half) / G) + 1):
				var p := Vector2(ix * G - half, iz * G - half)
				var u := (b2 - p).cross(c2 - p) / whole
				var v := (c2 - p).cross(a2 - p) / whole
				if u >= 0.0 and v >= 0.0 and u + v <= 1.0:
					out[iz * N + ix] = maxf(out[iz * N + ix], a.y * u + b.y * v + c.y * (1.0 - u - v))
	return out


func _cloud(kind: String, look: int, puffs: Array) -> void:
	var who := kind if kind != "pearly_gates" else "%s, look %d" % [kind, look]
	var solid := PackedVector3Array()
	for p: Array in puffs:
		var pts: PackedVector3Array = Clouds._puff_solid(p[0], p[1], p[2]).points
		for i in 6:   # (the rings it is made of)
			for j in 12:
				var four := []
				for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					four.append(pts[0] if e[0] == 0 else (pts[pts.size() - 1] if e[0] == 6 else pts[1 + (e[0] - 1) * 12 + e[1] % 12]))
				solid.append_array([four[0], four[1], four[2], four[0], four[2], four[3]])
	var under := _tops(solid)
	var was: int = Graphics.quality
	var meshes := []
	var house: Node3D
	for q in [0, 2]:
		Graphics.quality = q
		if house != null:
			house.free()
		house = HB.make(kind, look)
		meshes.append(["Cloud", "Shade", "Fluff"].map(func(n: String) -> Array:
			var mi: MeshInstance3D = house.find_child(n, true, false)
			return [mi.mesh, mi.material_override, mi.visible]))
	Graphics.quality = was
	check(meshes[0] == meshes[1], "%s: the same cloud on Low and on High" % who)
	var over := _tops((meshes[0][0][0] as Mesh).get_faces())
	var gaps := []
	var foot: Vector2 = {"cloud_cottage": Vector2(2.58, 1.98), "cloud_villa": Vector2(4.08, 2.48), "cloud_tower": Vector2(1.95, 1.95)}.get(kind, Vector2.ONE * -9.0) + Vector2.ONE * 0.2
	var marble := _blocks(house) if kind == "pearly_gates" else []
	for iz in range(1, N - 1):
		for ix in range(1, N - 1):
			var i := iz * N + ix
			var at := Vector2(ix - N / 2, iz - N / 2) * G
			var house_there := at.length() < foot.x if kind == "cloud_tower" else absf(at.x) < foot.x and absf(at.y) < foot.y
			for b: AABB in marble:   # (a pier or a curb stands there)
				house_there = house_there or b.grow(0.02).has_point(Vector3(at.x, under[i], at.y))
			# (where it is too steep to stand it may billow as it likes)
			if under[i] > 0.3 and not house_there and Vector2(under[i + 1] - under[i - 1], under[i + N] - under[i - N]).length() / (2.0 * G) < 1.0:
				gaps.append(over[i] - under[i])
	gaps.sort()
	var n := gaps.size()
	check(n > (500 if kind == "pearly_gates" else 2000) and gaps[n / 50] > -0.08 and gaps[n / 2] < 0.05 and gaps[n * 19 / 20] < 0.12,
			"%s: the cloud lies on what one stands on (%d places: 2%% %.3f, half %.3f, 95%% %.3f, most %.3f m over it)" % [who, n, gaps[n / 50], gaps[n / 2], gaps[n * 19 / 20], gaps[n - 1]])
	if kind == "pearly_gates":
		_way_free(who, house, meshes[0])
	house.free()


# The boxes one bumps into that are thick all ways (piers, curbs, posts, the desk).
static func _blocks(house: Node3D) -> Array:
	var out := []
	for cs: CollisionShape3D in house.find_child("Body", true, false).get_children():
		if cs.shape is BoxShape3D and (cs.shape.size as Vector3)[(cs.shape.size as Vector3).min_axis_index()] > 0.28:
			out.append(cs.transform * AABB(-cs.shape.size * 0.5, cs.shape.size))
	return out


# Nothing of the clouds, vapor and all, on the causeway, at the leaves that stand open or over the desk beside it.
func _way_free(who: String, house: Node3D, meshes: Array) -> void:
	var from := 99.0
	var low := 0
	for part in [0, 2]:
		var arr := (meshes[part][0] as Mesh).surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			var wide: float = 0.0 if part == 0 else (arr[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)[i].x
			from = minf(from, absf(vs[i].x) - wide)
			for b: AABB in _blocks(house):   # (the desk: the one block in front that is lower than a pier)
				if b.position.z > 1.9 and b.end.y < 1.6 and absf(b.get_center().x) > 2.0 and b.grow(wide).has_point(vs[i]):
					low += 1
	check(from > 1.65 and low == 0, "%s: its clouds leave the way through free (%.2f m from the middle, %d corners at the desk)" % [who, from, low])
