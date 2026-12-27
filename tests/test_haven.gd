# The "Heavenly countryside" scenery (Dec 26: haven_scenery.gd). Run:
#   godot --headless -s res://tests/test_haven.gd
# In every list and through a map's clean-up; built on High and Low within what it may cost, with land and without, on
# other sizes of map; nothing to bump into, no shadows, nothing inside the walls; her roads and walks go on from the map's
# own; what stands on the land stands on it as it is drawn; the same every time.
extends SceneTree

const Backdrop = preload("res://scripts/backdrop.gd")
const MapData = preload("res://scripts/map_data.gd")
const Graphics = preload("res://scripts/graphics.gd")
const MOST := {2: 40000, 0: 20000}   # triangles, on High and on Low

var failures := 0
var _tris := 0   # the last scenery's triangles


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# Every triangle's corners in the scenery's space, part by part: {name: PackedVector3Array}.
func _corners(n: Node3D) -> Dictionary:
	var all := {}
	_tris = 0
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		var multi: MultiMesh = g.multimesh if g is MultiMeshInstance3D else null
		var mesh: Mesh = multi.mesh if multi != null else g.mesh
		var own := PackedVector3Array()
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_INDEX] != null and arr[Mesh.ARRAY_INDEX].size() > 0:
				for i in arr[Mesh.ARRAY_INDEX]:
					own.append(v[i])
			else:
				own.append_array(v)
		var out := PackedVector3Array()
		if multi == null:
			out = (g as Node3D).transform * own
		else:
			# (its places are read from what the scenery wrote down: without a window a MultiMesh forgets them)
			var spots: Array = g.get_meta("spots", [])
			if spots.size() != multi.instance_count:
				spots = []
				failures += 1
				print("FAIL  %s: %d places written down of %d" % [g.name, spots.size(), multi.instance_count])
			var round_ := mesh is QuadMesh   # (a cloud turns to face you: anywhere in its reach)
			for t: Transform3D in spots:
				if round_:
					for k in 8:
						var d := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * 0.75
						out.append_array(PackedVector3Array([t.origin, t * d, t * d.rotated(Vector3.UP, TAU / 8.0)]))
				else:
					out.append_array(g.transform * t * own)
		all[str(g.name)] = out
		_tris += own.size() / 3 * (multi.instance_count if multi != null else 1)
	return all


# How many triangles come inside the walls (above the ground, on a flat map: it lies on the scenery's own).
func _inside(all: Dictionary, half: float, flat: bool) -> String:
	var bad := {}
	for part: String in all:
		var v: PackedVector3Array = all[part]
		for i in range(0, v.size(), 3):
			for w: Vector3 in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(0.5, 0.5, 0), Vector3(0, 0.5, 0.5), Vector3(0.5, 0, 0.5), Vector3(0.34, 0.33, 0.33)]:
				var p := v[i] * w.x + v[i + 1] * w.y + v[i + 2] * w.z
				if maxf(absf(p.x), absf(p.z)) < half and (not flat or p.y > -0.01):
					bad[part] = int(bad.get(part, 0)) + 1
					break
	return "" if bad.is_empty() else str(bad)


# The box round every corner of `part` that `keep` says yes to.
func _reach(v: PackedVector3Array, keep: Callable) -> AABB:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for p in v:
		if keep.call(p):
			lo = lo.min(p)
			hi = hi.max(p)
	return AABB(lo, hi - lo)


func _run() -> void:
	check(Backdrop.KINDS.find("haven") == 11 and Backdrop.KINDS == MapData.BACKDROPS and Backdrop.NAMES.size() == Backdrop.KINDS.size(),
			"it is in every list, in the same place")
	check(MapData.clean({"backdrop": "haven", "pieces": []})["backdrop"] == "haven" and MapData.clean_setting("backdrop", "haven") == "haven",
			"a map keeps it when it is saved, loaded and sent")
	var Haven = load("res://scripts/haven_scenery.gd")
	var warmed: Array = Haven.materials()
	check(warmed.size() == 9 and warmed.all(func(m): return m is ShaderMaterial and m.shader != null and not "instance uniform" in m.shader.code), "its shaders are there to warm, without an instance uniform")
	var grass: String = warmed[0].shader.code
	check("void grass_grow_top(" in grass and "void moss_top(" in grass and not "marble_col" in grass, "the land has the grass blocks' own grass")
	var was: int = Graphics.quality
	for q: int in [2, 0]:
		Graphics.quality = q
		for c: Array in [[52.0, false], [52.0, true], [24.0, false], [40.0, true]]:
			var half: float = c[0]
			var what := "%s, half %d, %s" % ["High" if q == 2 else "Low", int(half), "land" if c[1] else "flat"]
			seed(77)
			var expect := randi()
			seed(77)
			var n: Node3D = Backdrop.make("haven", half, "a map", half + 1.5 if c[1] else 0.0)
			var got := randi()
			var all := _corners(n)
			var tris := _tris
			var sound := true
			for part in all:
				for p: Vector3 in all[part]:
					sound = sound and p.is_finite()
			check(sound and all.has("NearLand") and all.has("FarLand") and all.has("Roads") and all.has("FarWorks") and all.has("NearOaks") and tris <= int(MOST[q]) and all.size() <= 26,
					"%s: built, %d triangles in %d draws" % [what, tris, all.size()])
			check(got == expect, "%s: the game's own random numbers are left alone" % what)
			var bumps := n.find_children("*", "CollisionObject3D", true, false).size() + n.find_children("*", "CollisionShape3D", true, false).size()
			var shadows := n.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF).size()
			var moving := n.find_children("*", "GPUParticles3D", true, false).size() + n.find_children("*", "CPUParticles3D", true, false).size() + n.find_children("*", "Light3D", true, false).size()
			var inside := _inside(all, half, not c[1])
			check(bumps == 0 and shadows == 0 and moving == 0 and inside == "", "%s: nothing to bump into, no shadows, particles or lights, nothing inside the walls %s" % [what, inside])
			if half == 52.0:
				# the map's last tiles end at z -63.51, x -64.41 and x -64.77, 9 m wide, their kerbs 0.45 up; its walks at z -63.71 and
				# -63.95 (0.32 up), x -64.42 (0.32) and x -64.70 (0.31)
				var road: PackedVector3Array = all["Roads"]
				var b := _reach(road, func(p): return p.z < -63.5 and p.x > -30.0)
				check(absf(b.position.x + 19.765) < 0.01 and absf(b.end.x + 10.765) < 0.01 and absf(b.end.z + 63.51) < 0.02 and absf(b.end.y - 0.45) < 0.001,
						"%s: the north road goes on from the map's own (%s)" % [what, b])
				for w: Array in [[-23.015, -64.41], [21.99, -64.77]]:
					b = _reach(road, func(p): return p.x < w[1] + 0.02 and absf(p.z - w[0]) < 6.0)
					check(absf(b.position.z - w[0] + 4.5) < 0.01 and absf(b.end.z - w[0] - 4.5) < 0.01 and absf(b.end.x - w[1]) < 0.02 and absf(b.end.y - 0.45) < 0.001,
							"%s: the west road at z %.0f goes on from the map's own (%s)" % [what, w[0], b])
				var walks := {"Walk0": [Vector2(-20.64, -63.71), 0.32], "Walk1": [Vector2(-9.895, -63.95), 0.32], "Walk2": [Vector2(-64.42, -28.38), 0.32], "Walk3": [Vector2(-64.70, 16.68), 0.31]}
				var good := true
				for w: String in walks:
					b = _reach(all[w], func(_p): return true)
					var at: Vector2 = walks[w][0]
					var north := w in ["Walk0", "Walk1"]
					var mid := b.get_center()
					good = good and absf(b.end.y - float(walks[w][1])) < 0.001 and (absf(b.end.z - at.y) < 0.02 and absf(mid.x - at.x) < 0.01 if north else absf(b.end.x - at.x) < 0.02 and absf(mid.z - at.y) < 0.01)
				check(good, "%s: the four walks go on from the map's own" % what)
			# the land goes from sheet to sheet without a gap: the last ring of one is the first of the other
			var near_v: PackedVector3Array = all["NearLand"]
			var far_v: PackedVector3Array = all["FarLand"]
			var rim := {}
			for p in near_v:
				rim[p] = true
			var shared := {}
			for p in far_v:
				if rim.has(p):
					shared[p] = true
			check(shared.size() == (96 if q == 0 else 152), "%s: the near and the far land meet corner to corner (%d)" % [what, shared.size()])
			# everything stands on the land as it is drawn (far out its triangles are big)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for p in near_v + far_v:
				st.add_vertex(p)
			var ground: TriangleMesh = st.commit().generate_triangle_mesh()
			var off := 0.0
			var on_road := 0
			for part: String in ["NearFirs", "NearOaks", "FarFirs", "FarOaks"]:
				for t: Transform3D in n.get_node(part).get_meta("spots"):
					var hit := ground.intersect_ray(t.origin + Vector3(0, 900, 0), Vector3.DOWN)
					off = maxf(off, 99.0 if hit.is_empty() else absf(t.origin.y - hit["position"].y))
					for r: Array in Haven.ROADS:
						var past := maxf(absf(t.origin.x), absf(t.origin.z)) - half
						if past < Haven.RING and (absf(t.origin.x - r[1] * half / 52.0) < 5.0 and t.origin.z < -half if r[0] == "n" else absf(t.origin.z - r[1] * half / 52.0) < 5.0 and t.origin.x < -half):
							on_road += 1
			check(off < 0.05 and on_road == 0, "%s: trees stand on the land (off by %.2f m at most), none on a road" % [what, off])
			# the gold lanes lie on it (known by their paint)
			var arr := (n.get_node("FarWorks") as MeshInstance3D).mesh.surface_get_arrays(0)
			var most := -99.0
			var least := 99.0
			var many := 0
			for i in arr[Mesh.ARRAY_TEX_UV2].size():
				if absf((arr[Mesh.ARRAY_TEX_UV2][i] as Vector2).x - Haven.PAVED) < 0.1:
					var p: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
					var hit := ground.intersect_ray(p + Vector3(0, 900, 0), Vector3.DOWN)
					var up: float = 99.0 if hit.is_empty() else p.y - hit["position"].y
					most = maxf(most, up)
					least = minf(least, up)
					many += 1
			check(many > 100 and least > 0.05 and most < 1.0, "%s: the lanes of gold lie on the land (%.2f to %.2f m up, %d corners)" % [what, least, most, many])
			# the same again, on every machine
			if half == 52.0:
				var m: Node3D = Backdrop.make("haven", half, "another name", half + 1.5 if c[1] else 0.0)
				check(_corners(m) == all, "%s: the same every time" % what)
				m.free()
			n.free()
	Graphics.quality = was
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
