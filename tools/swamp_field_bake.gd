# The steps of the lava swamp's playing field that only Godot can do (tools/swamp_field.py has the whole order; the thinning, the
# laying flat and the packing are ash_bake.gd's own), into assets/swamp/:
#   godot --headless -s res://tools/swamp_field_bake.gd -- --only=basalt               a kit as sculpted, thinned out and laid flat for its
#         picture: field_raw/basalt_uv.bin, and basalt_lods.bin with each version's triangles, for the painting and the putting together
#         (a lava tube: tube_w_solid_thin.bin too, what you bump into; --solids: only that)
#   godot --headless -s res://tools/swamp_field_bake.gd -- --pictures --only=basalt    its painted pictures, packed for the graphics card:
#         basalt_n.res, basalt_c.res
#   godot --headless -s res://tools/swamp_field_bake.gd -- --build [--only=basalt_hill,...]      what tools/swamp_field_build.py put together:
#         (with --pictures too: both)
#         NAME_high.res, NAME_low.res (each with its plainer versions) and NAME_solid.res (what you bump into: meta "shapes")
extends "res://tools/ash_bake.gd"

const BUILT := "res://tools/previews/field_raw/built/"


func _initialize() -> void:
	RAW = "res://tools/previews/field_raw/"
	OUT = "res://assets/swamp/"
	KIT = true
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	var args := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at(RAW):
		var name := f.get_basename()
		if f.get_extension() == "json" and (only.is_empty() or name in only):
			if "--pictures" in args:
				if FileAccess.file_exists(RAW + name + "_n.png"):
					_pack(name)
				if FileAccess.file_exists(RAW + name + "_close.png"):     # (its own grain, from close by)
					_pack(name + "_close", [""])
			elif not "--build" in args and FileAccess.file_exists(RAW + name + ("_solid.bin" if "--solids" in args else ".bin")):
				# (a kit's parts stand at 0, with many small undersides, not all of them quite flat; a lava tube stands on its own ground,
				# at the map's heights, and what is under it was left out when it was sculpted)
				FLOOR = -99.0 if name.begins_with("tube_") else -0.008
				if not "--solids" in args:
					_bake(name)
				_solid_thinned(name)
	if "--build" in args:
		for f in DirAccess.get_files_at(BUILT):
			if f.get_extension() == "json" and (only.is_empty() or f.get_basename() in only):
				_built(f.get_basename())
	quit()


# A kit may say how many triangles each of its parts is to have, version by version (its json's "parts": name -> [middle x, middle z,
# half x, half z, [High, Low, far, farther]]). All of them at once share them out by size: a few thousand between forty boards, and some get
# hundreds, some none. So each is thinned by itself, always out of the full one (a thin board skinned coarser falls apart), and swells again
# by what it lost: a corner taken away always leaves less of a thin thing. -1: not thinned at all, built corner by corner by the sculpting
# tool (KIT_built.json, name -> version -> [corners, normals, triangles]).
func _plainer_file(j: Dictionary) -> bool:
	return not j.has("parts")


func _version(name: String, j: Dictionary, k: int, a: Array, want: int) -> Array:
	if not j.has("parts"):
		return super(name, j, k, a, want)
	if _parts.is_empty():
		_take_apart(j["parts"], a)
		_built_parts = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + "_built.json")) if FileAccess.file_exists(RAW + name + "_built.json") else {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var x := PackedInt32Array()
	var said := []
	for p: String in j["parts"]:
		var goal := int(j["parts"][p][4][k])
		if goal == 0:
			continue
		var at := v.size()
		var full := _holds(_parts[p][Mesh.ARRAY_VERTEX], _parts[p][Mesh.ARRAY_INDEX])
		var off := 0.0
		var now := 0
		if goal < 0:
			var b: Array = _built_parts[p][str(k)]
			var bv := PackedVector3Array()
			for i in range(0, b[0].size(), 3):
				bv.append(Vector3(b[0][i], b[0][i + 1], b[0][i + 2]))
				n.append(Vector3(b[1][i], b[1][i + 1], b[1][i + 2]))
			v.append_array(bv)
			for i in b[2]:
				x.append(int(i) + at)
			now = b[2].size() / 3
			off = _holds(bv, PackedInt32Array(b[2])) / full - 1.0
		else:
			var got := _part(_parts[p], goal, full)
			var pv: PackedVector3Array = _parts[p][Mesh.ARRAY_VERTEX]
			var pn: PackedVector3Array = _parts[p][Mesh.ARRAY_NORMAL]
			off = _holds(pv, got) / full - 1.0
			var swell := clampf(-off * full / maxf(_area(pv, got), 0.0001), -0.002, 0.007)
			var mine := {}
			for i in got:
				if not mine.has(i):
					mine[i] = v.size()
					v.append(pv[i] + pn[i] * swell)
					n.append(pn[i])
				x.append(mine[i])
			now = got.size() / 3
			off = _holds(v, x.slice(x.size() - got.size())) / full - 1.0
		if (goal > 0 and now > goal * 1.15 + 4) or absf(off) > [0.06, 0.10, 0.18, 0.30][k]:
			said.append("%s %d%s, %+.0f %%" % [p, now, " for %d" % goal if goal > 0 else "", off * 100.0])
	print("   %s %d: %d triangles; off by more than a little: %s" % [name, k, x.size() / 3, ", ".join(said) if not said.is_empty() else "none"])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	return [out, x]


var _built_parts := {}
var _parts := {}       # part -> its own arrays


func _take_apart(parts: Dictionary, a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var names := parts.keys()
	var of := PackedInt32Array()          # (whose each corner is, and which of its own)
	var now := PackedInt32Array()
	of.resize(v.size())
	now.resize(v.size())
	var last := 0
	for i in v.size():
		for t in names.size():
			var q: Array = parts[names[(last + t) % names.size()]]
			if absf(v[i].x - q[0]) < q[2] and absf(v[i].z - q[1]) < q[3]:
				last = (last + t) % names.size()
				break
		of[i] = last
	for m in names.size():
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var px := PackedInt32Array()
		for i in v.size():
			if of[i] == m:
				now[i] = pv.size()
				pv.append(v[i])
				pn.append(n[i])
		for i in range(0, idx.size(), 3):
			if of[idx[i]] == m:
				px.append(now[idx[i]])
				px.append(now[idx[i + 1]])
				px.append(now[idx[i + 2]])
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = pv
		b[Mesh.ARRAY_NORMAL] = pn
		b[Mesh.ARRAY_INDEX] = px
		_parts[names[m]] = b


# One part, in as few or as many rounds as leave the most of it
func _part(a: Array, goal: int, full: float) -> PackedInt32Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var best := PackedInt32Array()
	var least := INF
	for rounds in [1, 2, 4]:
		var now := idx
		for step in range(1, rounds + 1):
			var st := SurfaceTool.new()
			st.create_from_arrays([v, a[Mesh.ARRAY_NORMAL], null, null, null, null, null, null, null, null, null, null, now], Mesh.PRIMITIVE_TRIANGLES)
			var got := st.generate_lod(0.6, 3 * int(maxf(goal, idx.size() / 3.0 * pow(goal * 3.0 / idx.size(), float(step) / rounds))))
			if got.size() > 0:
				now = got
		var bad := absf(_holds(v, now) / full - 1.0) + maxf(0.0, now.size() / 3.0 / goal - 1.1)
		if bad < least:
			least = bad
			best = now
		if least < 0.02:
			break
	return best


# What a whole sculpt (a lava tube) is to bump into, thinned out: its triangles' corners one after the other, for swamp_field_build.py
# (--solids: only that).
func _solid_thinned(name: String) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + ".json"))
	if int(j["solid_tris"]) <= 0:
		return
	var a := _read(RAW + name + "_solid.bin")
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	for i in _thin(a, a[Mesh.ARRAY_INDEX], int(j["solid_tris"])):
		out.append(v[i])
	var f := FileAccess.open(RAW + name + "_solid_thin.bin", FileAccess.WRITE)
	f.store_32(out.size())
	f.store_buffer(out.to_byte_array())
	f.close()
	print("   %s: solid %d triangles" % [name, out.size() / 3])


# built/NAME.bin: High, then Low. Each: how many corners, how many versions; places, normals, uv, which way its part is turned (a
# quaternion, halves), colours (r light or dark, g may glow, b what it is made of, a how open it is); then each version's error and triangles.
func _built(name: String) -> void:
	var f := FileAccess.open(BUILT + name + ".bin", FileAccess.READ)
	var said := name + ":"
	for q in ["_high", "_low"]:
		var n := f.get_32()
		var lists := f.get_32()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
		arr[Mesh.ARRAY_CUSTOM0] = f.get_buffer(n * 8)
		arr[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
		var lods := {}
		var tris := []
		for k in lists:
			var e := f.get_float()
			var x := f.get_buffer(f.get_32() * 4).to_int32_array()
			tris.append(x.size() / 3)
			if k == 0:
				arr[Mesh.ARRAY_INDEX] = x
			else:
				lods[e] = x
		var m := small(arr, lods, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		ResourceSaver.save(m, OUT + name + q + ".res", ResourceSaver.FLAG_COMPRESS)
		said += "  %s %s triangles, %d corners, %d KB" % [q.trim_prefix("_"), tris, n, FileAccess.get_file_as_bytes(OUT + name + q + ".res").size() / 1024]
	f.close()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BUILT + name + ".json"))
	var shapes := []
	for h: Array in j["hulls"]:
		var c := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for p: Array in h:
			pts.append(Vector3(p[0], p[1], p[2]))
		c.points = pts
		shapes.append(c)
	if not (j["faces"] as Array).is_empty():       # (corners of triangles, three by three: what no block can stand in for)
		var c := ConcavePolygonShape3D.new()
		c.backface_collision = true
		var pts := PackedVector3Array()
		for p: Array in j["faces"]:
			pts.append(Vector3(p[0], p[1], p[2]))
		c.set_faces(pts)
		shapes.append(c)
	var r := Resource.new()
	r.set_meta("shapes", shapes)
	ResourceSaver.save(r, OUT + name + "_solid.res", ResourceSaver.FLAG_COMPRESS)
	print(said + "  %d solid blocks, %d solid triangles" % [j["hulls"].size(), j["faces"].size() / 3])
