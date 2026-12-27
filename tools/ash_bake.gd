# The middle and the last step of making Ash Island's stone (see tools/ash_sculpt.py), into assets/ash/:
#   godot --headless -s res://tools/ash_bake.gd [-- --only=stone_tree,slab_ledge_low]        thins each sculpt out, lays it flat
#         for its picture: PIECE.res (the mesh, with plainer versions the engine swaps to as it gets smaller on screen),
#         PIECE_solid.res (what you bump into: a Resource, meta "shapes"), stone_tree_twigs.res (its thin branches) and, for the painting, ash_raw/PIECE_uv.bin
#   godot --headless -s res://tools/ash_bake.gd -- --pictures [--only=...]                   the painted pictures, packed for the
#         graphics card: PIECE_n.res, PIECE_c.res (Images; ash_rock.gd makes textures of them); a burnt tree (charred_*) also gets
#         its mesh made once more, from what the painting found out: where on char.res each of its corners lies
extends SceneTree

# (where from, where to; swamp_field_bake.gd uses all of this for its kits, with its own folders. KIT: only what is painted and put
# together later is written, and nothing the game loads)
var RAW := "res://tools/previews/ash_raw/"
var OUT := "res://assets/ash/"
var KIT := false
# the plainer versions: how far off the true surface (in lengths of the full one's edge), a how manieth of its triangles, how much
# coarser its own part of the picture, and where under the full one's part that lies (in 1024ths)
const PLAINER := [[0.22, 3, 3.0, 0], [0.6, 9, 6.0, 348], [1.5, 26, 11.0, 528]]
const STRIP := 344       # how much taller than wide the picture is for them (in 1024ths)
var FLOOR := -0.0195     # (under this is its underside)


func _initialize() -> void:
	var only := []
	var pictures := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		pictures = pictures or a == "--pictures"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for f in DirAccess.get_files_at(RAW):
		var name := f.get_basename()
		if f.get_extension() == "json" and not name.ends_with("_tubes") and (only.is_empty() or name in only):
			if "--twigs" in OS.get_cmdline_user_args():
				print(name, _twigs(name))
			elif "--solids" in OS.get_cmdline_user_args():
				print(name, _solid(name))
			elif pictures:
				_pack(name)
				if FileAccess.file_exists(RAW + name + "_mesh.bin"):
					_again(name)
			else:
				_bake(name)
	if pictures and only.is_empty() or "grain" in only:
		_pack("grain", [""])
	if pictures and only.is_empty() or "char" in only:
		_pack("char", [""])
	quit()


func _pack(name: String, tags := ["_n", "_c"]) -> void:
	var said := name
	for tag: String in tags:
		var img := Image.load_from_file(ProjectSettings.globalize_path(RAW + name + tag + ".png"))
		# (the colours at half the size: the fine grain comes from ash_rock.gd's close-up picture anyway; the burnt trees' shapes too:
		# the cracks in their bark come from char.res, theirs holds only what is bigger)
		if tag == "_c" or (tag == "_n" and name.begins_with("charred")):
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_TRILINEAR)
		if name == "char":       # (two heights: a channel each, the finest way to pack them)
			img.convert(Image.FORMAT_RG8)
		img.generate_mipmaps()
		if name == "char":
			img.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RG)
		else:
			img.compress_from_channels(Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGBA)
		ResourceSaver.save(img, OUT + name + tag + ".res", ResourceSaver.FLAG_COMPRESS)
		said += "  %s %dx%d %d KB" % [tag, img.get_width(), img.get_height(), FileAccess.get_file_as_bytes(OUT + name + tag + ".res").size() / 1024]
	print(said)


func _read(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	var n := f.get_32()
	var m := f.get_32()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_INDEX] = f.get_buffer(m * 12).to_int32_array()
	return a


# Thinned out to about so many triangles. The thinning can't touch a corner where the skin meets itself, and if a sculpt has many
# it takes too much away everywhere else (a ledge once lost a metre): so what it holds is measured, and if that is off it goes
# there in smaller steps, or stops sooner.
func _thin(a: Array, idx: PackedInt32Array, tris: int, off := 0.05) -> PackedInt32Array:
	if idx.size() <= tris * 3:
		return idx
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var full := _holds(v, idx)
	var best := idx
	for way in [[1.0, 1], [1.0, 3], [1.35, 4], [1.8, 4], [2.6, 5]]:
		var now := idx
		for step in range(1, way[1] + 1):
			var goal := maxi(int(tris * way[0]), int(idx.size() / 3.0 * pow(tris * way[0] * 3.0 / idx.size(), float(step) / way[1])))
			var st := SurfaceTool.new()
			st.create_from_arrays([v, a[Mesh.ARRAY_NORMAL], null, null, null, null, null, null, null, null, null, null, now], Mesh.PRIMITIVE_TRIANGLES)
			var got := st.generate_lod(0.6, goal * 3)
			if got.size() > 0:
				now = got
		best = now
		if absf(_holds(v, now) / full - 1.0) < off and now.size() / 3 < tris * way[0] * 1.5:
			break
		print("   (%d triangles asked for: %d, holding %.2f of it)" % [int(tris * way[0]), now.size() / 3, _holds(v, now) / full])
	return best


func _holds(v: PackedVector3Array, x: PackedInt32Array) -> float:
	var s := 0.0
	for i in range(0, x.size(), 3):
		s += v[x[i]].dot(v[x[i + 1]].cross(v[x[i + 2]]))
	return absf(s) / 6.0


# One version of a piece, laid flat into a square of `side` texels: [points, normals, uv (in texels), corners, texel (m), those
# of its underside]. Its underside, flat on the ground, takes no room in the picture (uv -1: plain dark stone).
func _flat(a: Array, idx: PackedInt32Array, side: int) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var now := {}
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var pi := PackedInt32Array()
	var under := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var flat := v[idx[i]].y < FLOOR and v[idx[i + 1]].y < FLOOR and v[idx[i + 2]].y < FLOOR
		for q in 3:
			var c := idx[i + q]
			if flat:
				under.append(c)
				continue
			if not now.has(c):
				now[c] = pv.size()
				pv.append(v[c])
				pn.append(n[c])
			pi.append(now[c])
	var m := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pv
	arr[Mesh.ARRAY_NORMAL] = pn
	arr[Mesh.ARRAY_INDEX] = pi
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# (how many metres a texel is, so that it all just fits)
	var texel := sqrt(_area(pv, pi) / (side * side * 0.70))
	var flat_mesh: ArrayMesh = null
	for _try in 14:
		flat_mesh = m.duplicate()
		var err := flat_mesh.lightmap_unwrap(Transform3D.IDENTITY, texel)
		var hint := flat_mesh.lightmap_size_hint
		if err == OK and maxi(hint.x, hint.y) <= side:
			break
		texel *= 1.05
	var u := flat_mesh.surface_get_arrays(0)
	pv = u[Mesh.ARRAY_VERTEX]
	pn = u[Mesh.ARRAY_NORMAL]
	pi = u[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = u[Mesh.ARRAY_TEX_UV2]
	for i in uv.size():
		uv[i] *= Vector2(flat_mesh.lightmap_size_hint)
	return [pv, pn, uv, pi, texel, under]


func _far(name: String, k: int, f: Array, uv: PackedVector2Array) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = f[0]
	arr[Mesh.ARRAY_NORMAL] = f[1]
	arr[Mesh.ARRAY_TEX_UV] = uv.slice(0, f[0].size())
	arr[Mesh.ARRAY_INDEX] = f[3]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ResourceSaver.save(m, OUT + "%s_far%d.res" % [name, k], ResourceSaver.FLAG_COMPRESS)


func _area(v: PackedVector3Array, x: PackedInt32Array) -> float:
	var s := 0.0
	for i in range(0, x.size(), 3):
		s += (v[x[i + 1]] - v[x[i]]).cross(v[x[i + 2]] - v[x[i]]).length() * 0.5
	return s


# (a kit with goals of its own for each part thins every version out of the full one: swamp_field_bake.gd)
func _plainer_file(_j: Dictionary) -> bool:
	return true


# The k-th version of a piece (0: the full one), thinned out: [arrays, which of their corners].
func _version(name: String, _j: Dictionary, k: int, a: Array, want: int) -> Array:
	var idx := _thin(a, a[Mesh.ARRAY_INDEX], want, 0.05 if k < 2 else 0.09)
	if idx.size() / 3 > want * 1.5:
		push_error("%s: asked for %d triangles, got %d" % [name, want, idx.size() / 3])
	return [a, idx]


func _bake(name: String) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + ".json"))
	var a := _read(RAW + name + ".bin")
	var res := int(j["tex"])
	var tall := res + STRIP * res / 1024
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var uv := PackedVector2Array()
	var all := PackedInt32Array()     # (every version's corners, for the painting)
	var first := PackedInt32Array()
	var lods := {}
	var edge := 0.0
	var said := "%s:" % name
	for k in PLAINER.size() + 1:
		var l: Array = [0.0, 1, 1.0, 0] if k == 0 else PLAINER[k - 1]
		if k > 0 and _plainer_file(j):
			a = _read(RAW + name + "_%d.bin" % k)
		var got := _version(name, j, k, a, int(j["tris"]) / int(l[1]))
		var v: PackedVector3Array = got[0][Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = got[1]
		var f := _flat(got[0], idx, res if k == 0 else int((res + 8) / float(l[2])) / 4 * 4 - 8)
		var at := Vector2.ZERO if k == 0 else Vector2(int(l[3]) * res / 1024, res + 4)
		var base := pv.size()
		pv.append_array(f[0])
		pn.append_array(f[1])
		for p: Vector2 in f[2]:
			uv.append((p + at) / Vector2(res, tall))
		var mine := PackedInt32Array()
		for i: int in f[3]:
			mine.append(i + base)
		all.append_array(mine)
		if k == 0:
			edge = sqrt(_area(f[0], f[3]) / (f[3].size() / 3.0))
		var now := {}
		for i: int in f[5]:
			if not now.has(i):
				now[i] = pv.size()
				pv.append(v[i])
				pn.append(Vector3.DOWN)
				uv.append(Vector2(-1, -1))
			mine.append(now[i])
		if k == 0:
			first = mine
		else:
			lods[edge * float(l[0])] = mine
			if k == 3 and not KIT and not name in ["stone_tree"] and not name.begins_with("charred"):      # (on its own too: ash_isle.gd measures its rocks by it)
				_far(name, k, f, uv.slice(base))
		said += " %d triangles (%.0f mm a texel)%s" % [mine.size() / 3, float(f[4]) * 1000.0, "," if k < PLAINER.size() else ";"]
	var f := FileAccess.open(RAW + name + "_uv.bin", FileAccess.WRITE)
	f.store_32(pv.size())
	f.store_32(all.size() / 3)
	f.store_32(res)
	f.store_32(tall)
	f.store_buffer(pv.to_byte_array())
	f.store_buffer(pn.to_byte_array())
	f.store_buffer(uv.to_byte_array())
	f.store_buffer(all.to_byte_array())
	f.close()
	if KIT or name.begins_with("charred"):
		f = FileAccess.open(RAW + name + "_lods.bin", FileAccess.WRITE)
		f.store_32(1 + lods.size())
		for e: float in [0.0] + lods.keys():
			var x: PackedInt32Array = first if e == 0.0 else lods[e]
			f.store_float(e)
			f.store_32(x.size())
			f.store_buffer(x.to_byte_array())
		f.close()
	if KIT:
		print(said + " %d corners" % pv.size())
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pv
	arr[Mesh.ARRAY_NORMAL] = pn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = first
	said += " %d corners" % pv.size()
	var out := small(arr, lods)
	said += _twigs(name)
	ResourceSaver.save(out, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	said += "; %d KB" % (FileAccess.get_file_as_bytes(OUT + name + ".res").size() / 1024)
	print(said + _solid(name))


# What you bump into (--solids: only that, nothing else is touched).
func _solid(name: String) -> String:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + ".json"))
	var said := ""
	var shapes := []
	if int(j["solid_tris"]) > 0:
		var s := _read(RAW + name + "_solid.bin")
		var sv: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
		var faces := PackedVector3Array()
		for i in _thin(s, s[Mesh.ARRAY_INDEX], int(j["solid_tris"])):
			faces.append(sv[i])
		var c := ConcavePolygonShape3D.new()
		c.backface_collision = true
		c.set_faces(faces)
		shapes.append(c)
		said += "; solid %d triangles" % (faces.size() / 3)
	for h: Array in j["hulls"]:
		var pts := PackedVector3Array()
		for p: Array in h:
			pts.append(Vector3(p[0], p[1], p[2]))
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		shapes.append(c)
	said += " + %d blocks" % j["hulls"].size()
	var r := Resource.new()
	r.set_meta("shapes", shapes)
	ResourceSaver.save(r, OUT + name + "_solid.res", ResourceSaver.FLAG_COMPRESS)
	return said


# A mesh with its corners packed in about half the room. (Packed, a corner's normal and tangent become one turn, and for a few
# turns the way back is wrong: a corner without a tangent of its own is given one that comes back right.)
static func small(arr: Array, lods := {}, more := 0) -> ArrayMesh:
	var own: bool = arr[Mesh.ARRAY_TANGENT] != null
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var t := PackedFloat32Array()
	var bad := range(n.size())
	var m: ArrayMesh
	if not own:
		t.resize(n.size() * 4)
	for tries in 1 if own else 6:
		for i: int in bad if not own else []:
			var a := n[i].cross(Vector3.UP if absf(n[i].y) < 0.8 else Vector3.RIGHT).normalized().rotated(n[i].normalized(), tries * 1.1)
			for k in 3:
				t[i * 4 + k] = a[k]
			t[i * 4 + 3] = 1.0
		if not own:
			arr[Mesh.ARRAY_TANGENT] = t
		m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | more)
		var got: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		bad = bad.filter(func(i: int) -> bool: return n[i].angle_to(got[i]) > 0.01)
		if bad.is_empty():
			break
	if not bad.is_empty():
		print("   %d corners' normals come back bent" % bad.size())
	return m


# A burnt tree's mesh with what ash_sculpt.py assemble() found out: UV2 where on char.res a corner lies, TANGENT which way the
# grain runs there.
func _again(name: String) -> void:
	var f := FileAccess.open(RAW + name + "_mesh.bin", FileAccess.READ)
	var n := f.get_32()
	var lists := f.get_32()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
	arr[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
	arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
	arr[Mesh.ARRAY_TEX_UV2] = f.get_buffer(n * 8).to_vector2_array()
	arr[Mesh.ARRAY_TANGENT] = f.get_buffer(n * 16).to_float32_array()
	var lods := {}
	for k in lists:
		var e := f.get_float()
		var x := f.get_buffer(f.get_32() * 4).to_int32_array()
		if k == 0:
			arr[Mesh.ARRAY_INDEX] = x
		else:
			lods[e] = x
	var m := small(arr, lods)
	ResourceSaver.save(m, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %d corners, %d KB" % [name, n, FileAccess.get_file_as_bytes(OUT + name + ".res").size() / 1024])


# A piece's thinnest branches, if it has any (--twigs: only those, nothing else is touched).
func _twigs(name: String) -> String:
	var thin: Variant = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + "_tubes.json")) if FileAccess.file_exists(RAW + name + "_tubes.json") else []
	if thin.is_empty():
		return ""
	var tw := small(_tubes(thin, name.begins_with("charred")))
	ResourceSaver.save(tw, OUT + name + "_twigs.res", ResourceSaver.FLAG_COMPRESS)
	return "; twigs %d" % (tw.surface_get_array_index_len(0) / 3)


# The thinnest branches: round tubes along lines of [x, y, z, thickness]. UV: round it and metres along it / its thickness,
# UV2 which way out of the twig a corner lies (packed), so the shader can keep a far twig a pixel wide.
# Both ends are closed (a branch can start a little thicker than the limb it comes out of: an open end shows its inside there,
# test_faces.gd), flat, or with a point for the burnt trees; those have more sides too (rounder).
func _tubes(lines: Array, rounder := false) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for l: Array in lines:
		var ends := []
		if rounder and l.size() > 1:
			for e: Array in [[l[0], l[1], 0.8], [l[-1], l[-2], 1.5]]:
				var from := Vector3(e[0][0], e[0][1], e[0][2])
				var out := (from - Vector3(e[1][0], e[1][1], e[1][2])).normalized() * float(e[0][3]) * float(e[2])
				ends.append([from.x + out.x, from.y + out.y, from.z + out.z, 0.0])
			l = [ends[0]] + l + [ends[1]]
		var thick := float(l[1 if rounder else 0][3])
		var k := 6 if thick > 0.05 else (5 if thick > 0.022 else 4)
		if rounder:
			k = 8 if thick > 0.045 else (6 if thick > 0.028 else 4)
		var side := Vector3.ZERO
		var along := 0.0
		var at := v.size()
		for i in l.size():
			var p := Vector3(l[i][0], l[i][1], l[i][2])
			var a := Vector3(l[maxi(i - 1, 0)][0], l[maxi(i - 1, 0)][1], l[maxi(i - 1, 0)][2])
			var b := Vector3(l[mini(i + 1, l.size() - 1)][0], l[mini(i + 1, l.size() - 1)][1], l[mini(i + 1, l.size() - 1)][2])
			var d := (b - a).normalized()
			if side == Vector3.ZERO:
				side = d.cross(Vector3(0.1, 1, 0.05)).normalized()
			side = (side - d * side.dot(d)).normalized()
			var up := d.cross(side)
			along += p.distance_to(a) if i > 0 else 0.0
			var r := float(l[i][3])
			for q in k + 1:
				var w := (q % k) * TAU / k
				var o := side * cos(w) + up * sin(w)
				v.append(p + o * r)
				n.append(o)
				uv.append(Vector2(float(q) / k, along))
				uv2.append(_oct(o))
				c.append(Color(clampf(float(l[clampi(i, 1, l.size() - 2)][3] if ends else r) * 4.0, 0.0, 1.0), 1, 1, 1))
			if i > 0:
				var s := at + (i - 1) * (k + 1)
				for q in k:
					if not (ends and i == 1):
						idx.append_array([s + q, s + k + 1 + q, s + q + 1])
					if not (ends and i == l.size() - 1):
						idx.append_array([s + q + 1, s + k + 1 + q, s + k + 2 + q])
		if ends.is_empty():
			var s := v.size() - k - 1
			for q in range(1, k - 1):
				idx.append_array([at, at + q, at + q + 1])
				if float(l[-1][3]) > 0.0075:       # (thinner than a pencil: nobody sees into it)
					idx.append_array([s, s + q + 1, s + q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


func _oct(d: Vector3) -> Vector2:
	d /= absf(d.x) + absf(d.y) + absf(d.z)
	if d.z < 0.0:
		return Vector2((1.0 - absf(d.y)) * (1.0 if d.x >= 0.0 else -1.0), (1.0 - absf(d.x)) * (1.0 if d.y >= 0.0 else -1.0))
	return Vector2(d.x, d.y)
