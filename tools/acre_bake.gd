# Thins out what tools/acre_sculpt.py sculpted and saves what the game loads (scripts/acre_shapes.gd):
#   godot --headless -s res://tools/acre_bake.gd [-- --only=urn_drape,letters]
#   ... -- --plainer   makes only the statues' plainer versions again, from the saved meshes themselves (the sculpts aren't needed)
# From tools/previews/acre_raw/NAME.bin + .json, into assets/graveyard/:
#   NAME.res       a mesh: places, normals, colors (alpha: how open it is). The two statues have plainer versions the engine
#                  swaps to as they get smaller on screen; the rest are laid into a stone's own mesh (acre_shapes.gd carved)
#   letters.res    the words cut in the stones, one picture (how deep the cut is)
extends SceneTree

const RAW := "res://tools/previews/acre_raw/"
const OUT := "res://assets/graveyard/"
# triangles, whether plainer versions go with it, and how high it stands (the statues on their pedestal: the stone's moss and
# streaks go by the height over the ground)
const TARGET := {
	"wings_and_halo": [5200, false],
	"winged_halo": [3400, false],
	"horns_and_flame": [2500, false],
	"small_flame": [1700, false],
	"urn_drape": [3600, false],
	"mourning_angel": [24000, true, 0.996],
	"resting_demon": [24000, true, 0.996],
}
const SwampBake = preload("res://tools/swamp_bake.gd")
const LATER := 2.0       # a statue's plainer versions wait until it is this many times farther off than they need: the light on its folds shows a change sooner than its outline
const STUCK := 1.15      # got this many times what it asked for: it gave up, and the result isn't to be trusted


func _initialize() -> void:
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	if "--plainer" in OS.get_cmdline_user_args():
		for name: String in TARGET:
			if TARGET[name][1] and (only.is_empty() or name in only):
				_again(name)
		quit()
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name: String in TARGET:
		if (only.is_empty() or name in only) and FileAccess.file_exists(RAW + name + ".json"):
			_bake(name)
	if only.is_empty() or "letters" in only:
		var im := Image.load_from_file(ProjectSettings.globalize_path(RAW + "letters.png"))
		im.convert(Image.FORMAT_L8)
		im.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(im), OUT + "letters.res", ResourceSaver.FLAG_COMPRESS)
		print("letters: %s, %d KB" % [im.get_size(), FileAccess.get_file_as_bytes(OUT + "letters.res").size() / 1024])
	quit()


func _bake(name: String) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW + name + ".json"))
	var f := FileAccess.open(RAW + name + ".bin", FileAccess.READ)
	var n := int(j["verts"])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
	a[Mesh.ARRAY_INDEX] = f.get_buffer(int(j["tris"]) * 12).to_int32_array()
	if TARGET[name].size() > 2:
		a[Mesh.ARRAY_VERTEX] = Transform3D(Basis(), Vector3(0, TARGET[name][2], 0)) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var want: int = TARGET[name][0]
	var part := _only(a, _thin(a, want))
	var folded := _folded(part)
	part = _only(part, _unfold(part))
	var both := _backed(part, name in ["urn_drape", "mourning_angel", "resting_demon"])
	var tris: int = (part[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	if tris - both > want * STUCK:
		push_error("%s: asked for %d triangles, got %d" % [name, want, tris])
	var lods: Dictionary = _plainer(part) if TARGET[name][1] else {}
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part, [], lods)
	m.set_meta("hulls", j["hulls"])
	ResourceSaver.save(m, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %d folded (%d at first), %d drawn from both sides; %d triangles down to %d (%d plainer), %s, %d KB" % [name, _folded(part), folded, both, int(j["tris"]), tris, lods.size(), m.get_aabb(), FileAccess.get_file_as_bytes(OUT + name + ".res").size() / 1024])


# The plainer versions the engine swaps to: its own, with a true distance each (swamp_bake.gd has the why).
func _plainer(a: Array) -> Dictionary:
	var lods := {}
	var got: Dictionary = SwampBake._plainer(a, 0)
	for e: float in got:
		lods[e * LATER] = got[e]
	return lods


# --plainer: a saved statue with its plainer versions made again. Every corner and triangle seen up close stays as it is.
func _again(name: String) -> void:
	var path := OUT + name + ".res"
	var old: ArrayMesh = load(path)
	var a := old.surface_get_arrays(0)
	var lods: Dictionary = _plainer(a)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	m.set_meta("hulls", old.get_meta("hulls"))
	var b := m.surface_get_arrays(0)      # (its normals are packed anew: they turn by up to 0.01 degrees)
	if [Mesh.ARRAY_VERTEX, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX].any(func(k: int) -> bool: return b[k] != a[k]) or m.surface_get_format(0) != old.surface_get_format(0) or m.get_aabb() != old.get_aabb():
		push_error("%s didn't come out as it went in: not saved" % name)
		return
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	var said := "%s: %d triangles, then" % [name, (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3]
	for e: float in lods:
		said += " %d (%.1f mm off)" % [(lods[e] as PackedInt32Array).size() / 3, e / LATER * 1000.0]
	print(said + ", %d KB" % (FileAccess.get_file_as_bytes(path).size() / 1024))


# The thinning folds the odd sliver over, and its back shows: each is closed up by drawing one of its corners onto another,
# whichever leaves the fewest folded round it.
func _unfold(a: Array) -> PackedInt32Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var x: PackedInt32Array = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	for go in 6:
		var at := {}         # corner: its triangles
		for i in range(0, x.size(), 3):
			if x[i] < 0:
				continue
			for k in 3:
				at.get_or_add(x[i + k], []).append(i)
		var left := 0
		for i in range(0, x.size(), 3):
			if x[i] < 0 or not _back(v, n, x[i], x[i + 1], x[i + 2]):
				continue
			left += 1
			var best := 1 << 30
			var how := []
			for k in 3:
				for o in [1, 2]:
					var from := x[i + k]
					var to := x[i + (k + int(o)) % 3]
					var was := 0
					var now := 0
					for t: int in at[from]:
						if x[t] < 0:
							continue
						var c := [x[t], x[t + 1], x[t + 2]]
						if not from in c:
							continue
						was += int(_back(v, n, c[0], c[1], c[2]))
						if to in c:
							continue
						for q in 3:
							if c[q] == from:
								c[q] = to
						now += int(_back(v, n, c[0], c[1], c[2]))
					if now < was and now * 1000 + int(v[from].distance_to(v[to]) * 10000.0) < best:
						best = now * 1000 + int(v[from].distance_to(v[to]) * 10000.0)
						how = [from, to]
			if how.is_empty():
				continue
			for t: int in at[how[0]]:
				if x[t] < 0:
					continue
				var c := [x[t], x[t + 1], x[t + 2]]
				if not how[0] in c:
					continue
				if how[1] in c:
					x[t] = -1
					continue
				for q in 3:
					if c[q] == how[0]:
						x[t + q] = how[1]
				(at[how[1]] as Array).append(t)
		if left == 0:
			break
	var out := PackedInt32Array()
	for i in range(0, x.size(), 3):
		if x[i] >= 0:
			out.append_array([x[i], x[i + 1], x[i + 2]])
	return out


# What slivers still show their backs (a look out from behind each one, every way: is anything in front of it?) are drawn from both
# sides. closed: carved all round; else a relief, that only its front half is looked at. Returns how many.
func _backed(a: Array, closed: bool) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	for i in x:
		faces.append(v[i])
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	var ways := []
	for i in 60:
		var y := 1.0 - (i + 0.5) / 30.0
		ways.append(Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y)))
	var out := x.duplicate()
	for i in range(0, x.size(), 3):
		var fn := (v[x[i + 2]] - v[x[i]]).cross(v[x[i + 1]] - v[x[i]]).normalized()
		var c := (v[x[i]] + v[x[i + 1]] + v[x[i + 2]]) / 3.0
		for d: Vector3 in ways:
			if d.dot(fn) > -0.03 or (not closed and d.z < 0.3):
				continue
			if tm.intersect_ray(c + d * 0.0004, d).is_empty():
				out.append_array([x[i], x[i + 2], x[i + 1]])
				break
	a[Mesh.ARRAY_INDEX] = out
	return (out.size() - x.size()) / 3


func _back(v: PackedVector3Array, n: PackedVector3Array, a: int, b: int, c: int) -> bool:
	var fn := (v[c] - v[a]).cross(v[b] - v[a])
	return fn.length() > 0.000001 and fn.normalized().dot((n[a] + n[b] + n[c]).normalized()) < 0.05


# How many triangles face against their corners' normals.
func _folded(a: Array) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var many := 0
	for i in range(0, x.size(), 3):
		many += int(_back(v, n, x[i], x[i + 1], x[i + 2]))
	return many


func _thin(a: Array, tris: int) -> PackedInt32Array:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if idx.size() <= tris * 3:
		return idx
	var st := SurfaceTool.new()
	st.create_from_arrays([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], null, null, null, null, null, null, null, null, null, null, idx], Mesh.PRIMITIVE_TRIANGLES)
	return st.generate_lod(0.5, tris * 3)


# The arrays with only the corners `idx` uses.
func _only(a: Array, idx: PackedInt32Array) -> Array:
	var now := {}
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var c := PackedColorArray()
	var x := PackedInt32Array()
	for i in idx:
		if not now.has(i):
			now[i] = v.size()
			v.append(a[Mesh.ARRAY_VERTEX][i])
			nn.append(a[Mesh.ARRAY_NORMAL][i])
			c.append(a[Mesh.ARRAY_COLOR][i])
		x.append(now[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_INDEX] = x
	return out
