# The scenery made for Ted's map Battleground (Dec 22: battleground_scenery.gd). Run:
#   godot --headless -s res://tests/test_battleground.gd
# In every list and through a map's clean-up; built on High and Low within what it may cost, with land and without, on
# other sizes of map; nothing to bump into and nothing inside the walls; the lava and the road go on from the map's own.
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
			var round_ := mesh is QuadMesh   # (a puff or an ember turns to face you: anywhere in its reach)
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


func _run() -> void:
	check(Backdrop.KINDS.find("battleground") == 8 and Backdrop.KINDS == MapData.BACKDROPS and Backdrop.NAMES.size() == Backdrop.KINDS.size(),
			"it is the last kind of scenery, in the same order in every list")
	check(MapData.clean({"backdrop": "battleground", "pieces": []})["backdrop"] == "battleground" and MapData.clean_setting("backdrop", "battleground") == "battleground",
			"a map keeps it when it is saved, loaded and sent")
	var was: int = Graphics.quality
	for q: int in [2, 0]:
		Graphics.quality = q
		for c: Array in [[32.0, true], [32.0, false], [20.0, true], [50.0, true], [50.0, false]]:
			var half: float = c[0]
			var what := "%s, half %d, %s" % ["High" if q == 2 else "Low", int(half), "land" if c[1] else "flat"]
			var n: Node3D = Backdrop.make("battleground", half, "Battleground", half + 1.5 if c[1] else 0.0)
			var all := _corners(n)
			var tris := _tris
			var sound := true
			for part in all:
				for p: Vector3 in all[part]:
					sound = sound and p.is_finite()
			check(sound and all.has("Land") and all.has("LavaRiver") and all.has("Road") and all.has("Firs") and tris <= int(MOST[q]) and all.size() <= 12,
					"%s: built, %d triangles in %d draws" % [what, tris, all.size()])
			var bumps := n.find_children("*", "CollisionObject3D", true, false).size() + n.find_children("*", "CollisionShape3D", true, false).size()
			var shadows := n.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF).size()
			var inside := _inside(all, half, not c[1])
			check(bumps == 0 and shadows == 0 and inside == "", "%s: nothing to bump into, no shadows, nothing inside the walls %s" % [what, inside])
			if half == 32.0 and c[1]:
				# the moat ends at (14, -32.7), lava 1.17 m either side at 0.12 up (its edges 0.12 m into the banks); the road at its
				# last piece, by (9.6, 32.8)
				var lo := Vector3.INF
				var hi := -Vector3.INF
				for p: Vector3 in all["LavaRiver"]:
					if p.z > -32.9 and absf(p.x - 14.0) < 6.0:
						lo = lo.min(p)
						hi = hi.max(p)
				check(absf(lo.x - 12.71) < 0.03 and absf(hi.x - 15.29) < 0.03 and absf(hi.z + 32.7) < 0.06 and absf(hi.y - 0.12) < 0.04,
						"%s: the lava goes on from the moat's own (x %.2f to %.2f, z %.2f, y %.2f)" % [what, lo.x, hi.x, hi.z, hi.y])
				var near := Vector3.INF
				for p: Vector3 in all["Road"]:
					if Vector2(p.x - 9.6, p.z - 32.8).length() < Vector2(near.x - 9.6, near.z - 32.8).length():
						near = p
				check(Vector2(near.x - 9.6, near.z - 32.8).length() < 0.15 and absf(near.y - 0.67) < 0.15, "%s: the road goes on from the map's own (%s)" % [what, near])
			# everything stands on the land as it is drawn (far out its triangles are big): no tree in the air or buried, and
			# the far road (it is in "Rocks", known by its colour) lies on it
			var ground: TriangleMesh = (n.get_node("Land") as MeshInstance3D).mesh.generate_triangle_mesh()
			var off := 0.0
			for part: String in ["Firs", "Oaks", "DeadTrees"]:
				for t: Transform3D in n.get_node(part).get_meta("spots"):
					var hit := ground.intersect_ray(t.origin + Vector3(0, 500, 0), Vector3.DOWN)
					off = maxf(off, 99.0 if hit.is_empty() else absf(t.origin.y - hit["position"].y))
			var arr := (n.get_node("Rocks") as MeshInstance3D).mesh.surface_get_arrays(0)
			var most := -99.0
			var least := 99.0
			var far := 0
			var top := Color(0.52, 0.43, 0.38).darkened(0.03)
			for i in arr[Mesh.ARRAY_COLOR].size():
				var cc: Color = arr[Mesh.ARRAY_COLOR][i]
				if absf(cc.r - top.r) + absf(cc.g - top.g) + absf(cc.b - top.b) < 0.012:
					var p: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
					var hit := ground.intersect_ray(p + Vector3(0, 500, 0), Vector3.DOWN)
					var up: float = 99.0 if hit.is_empty() else p.y - hit["position"].y
					most = maxf(most, up)
					least = minf(least, up)
					far += 1
			check(off < 0.05 and far > 50 and least > 0.1 and most < 0.6, "%s: trees stand on the land (off by %.2f m at most), the far road lies on it (%.2f to %.2f m up, %d corners)" % [what, off, least, most, far])
			# the same again, on every machine
			if half == 32.0:
				var m: Node3D = Backdrop.make("battleground", half, "another name", half + 1.5 if c[1] else 0.0)
				check(_corners(m) == all, "%s: the same every time" % what)
				m.free()
			n.free()
	Graphics.quality = was
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
