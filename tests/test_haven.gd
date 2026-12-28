# The "Heavenly countryside" scenery (Dec 26: haven_scenery.gd). Run:
#   godot --headless -s res://tests/test_haven.gd
# In every list and through a map's clean-up; built on High and Low within what it may cost, with land and without, on
# other sizes of map; nothing to bump into, no shadows, nothing inside the walls; her roads and walks go on from the map's
# own; what stands on the land stands on it as it is drawn; the same every time.
# Roads of maps made up here, out by any side, straight or at a slant, with no, one and two sidewalks: the gold goes on as wide as the asphalt
# came, between the same walks, from under the gate's threshold, and nothing of the asphalt comes out on that side of it.
extends SceneTree

const Backdrop = preload("res://scripts/backdrop.gd")
const MapData = preload("res://scripts/map_data.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Roads = preload("res://scripts/haven_roads.gd")
const MOST := {2: 40000, 0: 20000}   # triangles, on High and on Low

var failures := 0
var _tris := 0   # the last scenery's triangles
var _at := Vector3.ZERO   # where `_sunk` found the least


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
					for r: Dictionary in Roads.drawn_for(half):
						var d := Vector2(t.origin.x, t.origin.z) - (r["at"] as Vector2)
						if absf(d.dot(r["x"])) < float(r["out"]) + 0.6 and d.dot(r["dir"]) > 0.0 and maxf(absf(t.origin.x), absf(t.origin.z)) - half < Haven.RING:
							on_road += 1
			check(off < 0.05 and on_road == 0, "%s: trees stand on the land (off by %.2f m at most), none on a road" % [what, off])
			# the gold lanes lie on it (known by their paint)
			var arr := (n.get_node("FarWorks") as MeshInstance3D).mesh.surface_get_arrays(0)
			var most := -99.0
			var top := Vector3.ZERO
			var least := 99.0
			var many := 0
			for i in arr[Mesh.ARRAY_TEX_UV2].size():
				if absf((arr[Mesh.ARRAY_TEX_UV2][i] as Vector2).x - Haven.PAVED) < 0.1:
					var p: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
					var hit := ground.intersect_ray(p + Vector3(0, 900, 0), Vector3.DOWN)
					var up: float = 99.0 if hit.is_empty() else p.y - hit["position"].y
					if up > most:
						top = p
					most = maxf(most, up)
					least = minf(least, up)
					many += 1
			check(many > 100 and least > 0.02 and most < 1.0, "%s: the lanes of gold lie on the land (%.2f to %.2f m up, the most at %s, %d corners)" % [what, least, most, top, many])
			var under := _sunk(n, ground)
			check(under > 0.01, "%s: nowhere does the land come up through the gold or the walks (%.2f m under them at least, at %s)" % [what, under, _at])
			# the same again, on every machine
			if half == 52.0:
				var m: Node3D = Backdrop.make("haven", half, "another name", half + 1.5 if c[1] else 0.0)
				check(_corners(m) == all, "%s: the same every time" % what)
				m.free()
			n.free()
	_own_roads()
	Graphics.quality = was
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# How far the drawn land stays under the gold and the walks, at the closest: tried all over every triangle of them, not only at the corners.
func _sunk(n: Node3D, ground: TriangleMesh) -> float:
	var least := 99.0
	for f: Array in _paved(n):
		for w: Vector3 in [Vector3(0.34, 0.33, 0.33), Vector3(0.5, 0.5, 0), Vector3(0, 0.5, 0.5), Vector3(0.5, 0, 0.5), Vector3(0.7, 0.15, 0.15), Vector3(0.15, 0.7, 0.15), Vector3(0.15, 0.15, 0.7)]:
			var p: Vector3 = f[1] * w.x + f[2] * w.y + f[3] * w.z
			var hit := ground.intersect_ray(p + Vector3(0, 900, 0), Vector3.DOWN)
			var up: float = -99.0 if hit.is_empty() else p.y - (hit["position"] as Vector3).y
			if up < least:
				least = up
				_at = p
	return least


# The triangles of the lanes that are walked or driven on: [what they are painted as, corner, corner, corner].
func _paved(n: Node3D) -> Array:
	var Haven = load("res://scripts/haven_scenery.gd")
	var arr := (n.get_node("FarWorks") as MeshInstance3D).mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := []
	for i in range(0, idx.size(), 3):
		var what := roundi(uv2[idx[i]].x)
		if what in [Haven.PAVED, Haven.SLABS, Haven.BROKEN, Haven.SMALL]:
			out.append([what, v[idx[i]], v[idx[i + 1]], v[idx[i + 2]]])
	return out


func _road(x: float, z: float, yaw := 0.0, more := {}) -> Dictionary:
	var p := {"type": "model", "model": "city/road_straight", "pos": [x, 0.0, z], "rot": [0.0, yaw, 0.0], "color": "#c1bbbb"}
	p.merge(more, true)
	return p


# A walk of `kind` beside a road whose last tile ends at `at` and goes `dir`: `off` to the +x or +z side of its middle.
func _walk(at: Vector2, dir: Vector2, off: float, wide := 1.75, kind := "sidewalk", more := {}) -> Dictionary:
	var x := Vector2(-dir.y, dir.x)
	x = x if x.x + x.y > 0.0 else -x
	var c := at - dir * 15.0 + x * off
	var p := {"type": "ground", "look": load("res://scripts/ground_block.gd").KINDS.keys().find(kind), "pos": [c.x, 0.08, c.y], "size": [wide, 0.24, 30.0],
			"rot": [0.0, rad_to_deg(atan2(-dir.x, -dir.y)), 0.0]}
	p.merge(more, true)
	return p


# Two tiles in a line, the last one's middle `mid`, going `dir`: [the pieces, where it ends].
func _line(mid: Vector2, dir: Vector2, more := {}, wide := 1.0) -> Array:
	var yaw := rad_to_deg(atan2(-dir.x, -dir.y))
	var m := more.duplicate()
	if wide != 1.0:
		m["size"] = [wide, 1.0, 1.0]
	var back := mid - dir * 9.0
	return [[_road(mid.x, mid.y, yaw, m), _road(back.x, back.y, yaw, m)], mid + dir * 4.5]


func _own_roads() -> void:
	var Haven = load("res://scripts/haven_scenery.gd")
	var n_ := Vector2(0, -1)
	var e_ := Vector2(1, 0)
	var s_ := Vector2(0, 1)
	var w_ := Vector2(-1, 0)
	var cases := []   # [what, half, the pieces, [the roads out: at, dir, half as wide, [walks: off, wide, how painted]]]
	for c: Array in [["north, no walk", 52.0, Vector2(10, -50), n_, []], ["north, one walk on the left", 52.0, Vector2(10, -50), n_, [-5.4]], ["north, one walk on the right", 52.0, Vector2(10, -50), n_, [5.4]],
			["north, two walks", 52.0, Vector2(10, -50), n_, [-5.4, 5.4]], ["east, two walks", 40.0, Vector2(41, 6), e_, [-5.4, 5.4]], ["east, one walk", 40.0, Vector2(41, 6), e_, [5.4]],
			["south, one walk", 40.0, Vector2(-8, 38), s_, [-5.4]], ["south, two walks", 30.0, Vector2(4, 32), s_, [-5.4, 5.4]], ["west, no walk", 30.0, Vector2(-31, 3), w_, []],
			["north at a slant of 25 degrees, two walks", 52.0, Vector2(6, -51), n_.rotated(deg_to_rad(25.0)), [-5.4, 5.4]],
			["east at a slant of 40 degrees, one walk", 40.0, Vector2(40, -5), e_.rotated(deg_to_rad(-40.0)), [5.4]],
			["south at a slant of 15 degrees, no walk", 40.0, Vector2(9, 37), s_.rotated(deg_to_rad(15.0)), []]]:
		var line := _line(c[2], c[3])
		var pieces: Array = line[0]
		var walks := []
		for off: float in c[4]:
			pieces.append(_walk(line[1], c[3], off))
			walks.append([off, 1.75, Haven.SLABS])
		cases.append([c[0], c[1], pieces, [[line[1], c[3], 4.5, walks]]])
	var wide := _line(Vector2(0, -51), n_, {}, 1.5)
	wide[0].append(_walk(wide[1], n_, 8.0, 2.4, "crazy", {"wear": 1}))
	wide[0].append(_walk(wide[1], n_, -7.5, 1.2, "cobbles"))
	cases.append(["north, half as wide again, a path of crazy paving and one of cobbles", 52.0, wide[0], [[wide[1], n_, 6.75, [[-7.5, 1.2, Haven.SMALL], [8.0, 2.4, Haven.BROKEN]]]]])
	# a crossroads at the wall's foot, a lawn and a plaza beside it that are no walks, and roads that stay inside
	var cross := _line(Vector2(37, 0), e_)
	cross[0].append({"type": "model", "model": "city/road_junction", "pos": [37.0, 0.0, 9.0]})
	cross[0].append({"type": "model", "model": "city/road_tsplit", "pos": [0.0, 0.0, -36.0], "rot": [0.0, 0.0, 0.0]})
	cross[0].append(_walk(Vector2(41.5, 0), e_, -8.0, 7.0))
	cross[0].append(_walk(Vector2(41.5, 0), e_, -5.4, 1.75, "grass"))
	cross[0].append(_road(0, 20))
	cases.append(["a road and a T out by two sides, lawn and plaza beside them", 40.0, cross[0], [[Vector2(41.5, 0), e_, 4.5, []], [Vector2(0, -40.5), n_, 4.5, []]]])
	cases.append(["a row of tiles pulled out in one piece", 40.0, [{"type": "model", "model": "city/road_straight", "pos": [12.0, 0.0, -41.0], "repeat2": 3}], [[Vector2(12, -45.5), n_, 4.5, []]]])
	# six of them, with walks on both sides
	var six := [[], []]
	for e: Array in [[Vector2(-20, -50), n_], [Vector2(15, -50), n_], [Vector2(51, -10), e_], [Vector2(51, 25), e_], [Vector2(0, 51), s_], [Vector2(-51, 12), w_]]:
		var line := _line(e[0], e[1])
		six[0].append_array(line[0] + [_walk(line[1], e[1], -5.4), _walk(line[1], e[1], 5.4)])
		six[1].append([line[1], e[1], 4.5, [[-5.4, 1.75, Haven.SLABS], [5.4, 1.75, Haven.SLABS]]])
	cases.append(["six roads", 52.0, six[0], six[1]])
	for c: Array in cases:
		var half: float = c[1]
		var map: Dictionary = MapData.clean({"backdrop": "haven", "size": half, "pieces": c[2]})
		var got: Array = Roads.leaving(map["pieces"], half, Haven.RING)
		var same: bool = got.size() == c[3].size()
		for want: Array in c[3]:
			var hit := got.filter(func(r: Dictionary) -> bool: return (r["at"] as Vector2).distance_to(want[0]) < 0.02 and (r["dir"] as Vector2).distance_to(want[1]) < 0.002)
			same = same and hit.size() == 1 and absf(hit[0]["w"] - want[2]) < 0.001 and hit[0]["walks"].size() == want[3].size()
			for i in want[3].size() if same else 0:
				same = same and absf(hit[0]["walks"][i]["off"] - want[3][i][0]) < 0.01 and absf(hit[0]["walks"][i]["wide"] - want[3][i][1]) < 0.001 and absf(hit[0]["walks"][i]["end"]) < 0.02
		check(same, "%s: found as it is (%d)" % [c[0], got.size()])
		if not same:
			print("   ", got)
			continue
		for q: int in [2, 0]:
			Graphics.quality = q
			var n: Node3D = Backdrop.make("haven", half, "a map", 0.0, Color.WHITE, null, false, map["pieces"])
			var what := "%s, %s" % [c[0], "High" if q == 2 else "Low"]
			var all := _corners(n)
			var inside := _inside(all, half, true)
			var more: int = maxi(c[3].size() - 3, 0)   # (a gate and a lane more than it was drawn for)
			check(_tris <= int(MOST[q]) + 2200 * more and all.size() <= 26 + 5 * more and inside == "", "%s: %d triangles in %d draws, nothing inside the walls %s" % [what, _tris, all.size(), inside])
			_goes_on(n, all, half, c[3], what, Haven)
			n.free()
	# none of its own: the three it was drawn for, as before
	var none: Array = Roads.leaving([_road(0, 0), _road(0, 9)], 52.0, Haven.RING)
	check(none.is_empty(), "a map whose roads all stay inside has none that leave")
	# far more road than any map has room for, all of it at the edge: at most six are carried on, and nobody waits for it
	var heap := []
	for i in 40:
		heap.append({"type": "model", "model": "city/road_junction", "pos": [-30.0 + i * 0.01, 0.0, 27.0 + i * 0.01], "size": [0.1, 0.1, 0.1], "repeat": 40, "repeat2": 40})
	var full: Dictionary = MapData.clean({"backdrop": "haven", "size": 28.0, "pieces": heap})
	var t0 := Time.get_ticks_msec()
	var few: Array = Roads.leaving(full["pieces"], 28.0, Haven.RING)
	var took := Time.get_ticks_msec() - t0
	check(few.size() <= Roads.MOST and took < 3000, "a map with 64,000 road tiles in a heap at its edge loads as well (%d roads, %d ms)" % [few.size(), took])
	Graphics.quality = 2
	var a: Node3D = Backdrop.make("haven", 52.0, "a map")
	var b: Node3D = Backdrop.make("haven", 52.0, "a map", 0.0, Color.WHITE, null, false, [_road(0, 0), _road(0, 9)])
	check(_corners(a) == _corners(b), "...and gets the scenery's own three")
	a.free()
	b.free()


# Past the gate the gold is as wide as the asphalt was, a kerb on both sides, a walk where one came and grass where none did; gray and gold
# both end under the threshold.
func _goes_on(n: Node3D, all: Dictionary, half: float, roads: Array, what: String, Haven) -> void:
	var paved := _paved(n)
	var works := TriangleMesh.new()
	works.create_from_faces(all["FarWorks"])
	var kinds := {}   # how it is painted -> its triangles
	for f: Array in paved:
		if not kinds.has(f[0]):
			kinds[f[0]] = PackedVector3Array()
		kinds[f[0]].append_array(PackedVector3Array([f[1], f[2], f[3]]))
	var shapes := {}
	for k: int in kinds:
		shapes[k] = TriangleMesh.new()
		shapes[k].create_from_faces(kinds[k])
	var down := func(shape: TriangleMesh, p: Vector2) -> float:
		var hit := shape.intersect_ray(Vector3(p.x, 6.0, p.y), Vector3.DOWN) if shape != null else {}
		return -9.0 if hit.is_empty() else (hit["position"] as Vector3).y
	for r: Array in roads:
		var at: Vector2 = r[0]
		var dir: Vector2 = r[1]
		var w: float = r[2]
		var x := Vector2(-dir.y, dir.x)
		x = x if x.x + x.y > 0.0 else -x
		var gate := -1.0   # (where the hedge's line crosses the road: found by its own sums)
		for i in 9000:
			var p := at + dir * i * 0.01
			if p.length() >= Backdrop._rounded_square(p.normalized(), half + Haven.RING - 40.0, 40.0):
				gate = i * 0.01
				break
		# the gray: every bit of it that lies along this road
		var from := 99.0
		var to := -99.0
		var side := [0.0, 0.0]
		for part: String in all:
			if part.begins_with("Road") or (part.begins_with("Walk") and not part.ends_with("b")):
				for p: Vector3 in all[part]:
					var d := Vector2(p.x, p.z) - at
					if absf(d.dot(x)) < w + 4.0 and d.dot(dir) > -14.0:
						to = maxf(to, d.dot(dir))
						if part.begins_with("Road") and p.y > 0.2:
							from = minf(from, d.dot(dir))
						side[0] = minf(side[0], d.dot(x))
						side[1] = maxf(side[1], d.dot(x))
		check(to < gate + Haven.SILL - 0.1 and to > gate - Haven.SILL + 0.1 and from < 0.01, "%s: the asphalt goes on from the map's own and ends under the threshold (%.2f of %.2f)" % [what, to, gate])
		var out := [-w, w]
		for k: Array in r[3]:
			out[0 if k[0] < 0.0 else 1] = k[0] + k[1] * 0.5 * signf(k[0])
		check(absf(side[0] - out[0]) < 0.01 and absf(side[1] - out[1]) < 0.01, "%s: up to the gate it is as wide as it came, walks and all (%.2f to %.2f)" % [what, side[0], side[1]])
		# the gold, just past the threshold and further out on the straight
		var good := true
		var notes := ""
		for t: float in [gate + Haven.SILL + 0.06, gate + Haven.SILL + 1.5]:
			var mid := at + dir * t
			for f: float in [-0.97, -0.5, 0.0, 0.5, 0.97]:
				var y: float = down.call(shapes[Haven.PAVED], mid + x * f * w * 0.9)
				if absf(y - 0.315) > (0.04 if t < gate + 2.0 else 0.4):
					good = false
					notes += " gold %.2f: %.3f" % [f, y]
			for sg: float in [-1.0, 1.0]:
				var edge: float = down.call(works, mid + x * sg * w * 0.965)
				var gold: float = down.call(works, mid + x * sg * w * 0.85)
				if absf(edge - gold - 0.135) > 0.02 or down.call(shapes[Haven.PAVED], mid + x * sg * w * 0.905) > -8.0:
					good = false
					notes += " kerb %.0f: %.3f over %.3f" % [sg, edge, gold]
				var walk: Array = r[3].filter(func(k: Array) -> bool: return signf(k[0]) == sg)
				if walk.is_empty():
					for k: int in shapes:
						if down.call(shapes[k], mid + x * sg * (w + 0.4)) > -8.0 or down.call(shapes[k], mid + x * sg * (w + 1.2)) > -8.0:
							good = false
							notes += " a walk where none came"
				else:
					for f: float in [-0.45, 0.0, 0.45]:
						var y: float = down.call(shapes.get(walk[0][2]), mid + x * (walk[0][0] + f * walk[0][1]))
						if absf(y - 0.32) > (0.04 if t < gate + 2.0 else 0.4):
							good = false
							notes += " walk %.2f: %.3f" % [f, y]
					if down.call(shapes.get(walk[0][2]), mid + x * (walk[0][0] + 0.55 * walk[0][1] * sg)) > -8.0:
						good = false
						notes += " a walk too wide"
		check(good, "%s: the gold goes on as wide and as high, a kerb either side, the same walks%s" % [what, notes])
		var first := 99.0
		for f: Array in paved:
			for i in 3:
				var d := Vector2(f[i + 1].x, f[i + 1].z) - at
				if absf(d.dot(x)) < w + 6.0 and d.dot(dir) < gate + 12.0 and d.dot(dir) > 0.0:   # (a gate on the other side of the map lies behind)
					first = minf(first, d.dot(dir))
		check(first > gate - Haven.SILL + 0.1 and first < gate + Haven.SILL - 0.1, "%s: the gold starts under it too (%.2f)" % [what, first])
		var under := _sunk(n, _land(all))
		check(under > 0.005, "%s: the land stays under it (%.2f m, at %s)" % [what, under, _at])


func _land(all: Dictionary) -> TriangleMesh:
	var t := TriangleMesh.new()
	t.create_from_faces(all["NearLand"] + all["FarLand"])
	return t
