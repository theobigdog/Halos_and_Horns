# The horns on the Horn Mill's stands (horn_mill.gd): twelve pairs out of the Wardrobe, made by their own scripts (tall/crowns/horns_...gd)
# and in their own materials, so they look as they do on a demon, but with about a quarter of the triangles: a stand is looked at from two
# meters and more, and seven full pairs would be as heavy as the whole mill may be.
#
# Made once, and kept on disk with the pieces of the characters (piece_cache.gd), whose hash of a crown's sources says when to make them again.
# They come ready built with the game, as the stock sets do (body_pack.gd): making all twelve takes two seconds, reading them a tenth of one.
extends RefCounted

const PieceCache = preload("res://scripts/piece_cache.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")

# In the order they come out of the mill, stroke by stroke. The first six stand on it as a round starts: 0 in front, then 11, 10, 9, 8, 7.
const KINDS := ["ibex", "serpent", "croissant", "spine", "chili", "scorpion", "batwing", "kudu", "tentacle", "beetle", "hands", "ruby"]
const LIGHT := 640           # triangles for each horn of a pair, about
const LONG := 0.035          # m, on a head of the usual size: a piece of a horn as long as this is not left out
const MAKE := 7              # one more whenever _thinned changes

static var _have := {}       # kind -> [[name, mesh, material, where, casts a shadow, extra_cull_margin, a scrap of the mesh: one triangle,
                             # what glows over it while it is hot], ...]
static var _guard := Mutex.new()     # for _have, never held for long


# The Wardrobe's script a pair comes from.
static func source(kind: String) -> String:
	return "res://scripts/tall/crowns/horns_%s.gd" % kind


# What a pair is made of: see _have.
static func parts(kind: String) -> Array:
	var had = _known(kind)
	if had != null:
		return had
	# The kept pieces are the body builder's too, and it may be in the middle of a body. No blind wait for it: what it asks the renderer is
	# answered by the main thread, so the two would wait for each other for good.
	var lock: Mutex = load("res://scripts/characters.gd").build_lock
	BgTasks.serve_until(func() -> bool: return not lock.try_lock())
	had = _known(kind)     # (made by somebody else meanwhile)
	if had == null:
		had = _made(kind)
		_guard.lock()
		_have[kind] = had
		_guard.unlock()
	lock.unlock()
	return had


static func _known(kind: String) -> Variant:
	_guard.lock()
	var had = _have.get(kind)
	_guard.unlock()
	return had


# As if none had been asked for yet (body_pack.gd: to see which come with the game).
static func forget() -> void:
	_guard.lock()
	_have.clear()
	_guard.unlock()


static func _made(kind: String) -> Array:
	var path := source(kind)
	var n := PieceCache.node("mill horns %s %d %d" % [kind, MAKE, LIGHT], PieceCache.source_hash(path), func() -> Node3D: return _thinned(load(path).crown(head())))
	var out := []
	var films := {}
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var at := mi.transform
		var up := mi.get_parent()
		while up != null and up != n:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		out.append([str(mi.name), mi.mesh, mi.material_override, n.transform * at, mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, mi.extra_cull_margin, _scrap(mi.mesh), _film(mi.material_override, films) if str(mi.name).begins_with("Horn") else null])
	n.free()
	return out


# The heat over horns of this material: horn_mill_shaders.gd's, and where the horns move, moving with them.
static func _film(own: Material, had: Dictionary) -> ShaderMaterial:
	var SH: GDScript = load("res://scripts/horn_mill_shaders.gd")
	var code: String = (own as ShaderMaterial).shader.code if own is ShaderMaterial else ""
	var at := code.find("void vertex()")
	if at < 0 or not "TIME" in code.substr(at, code.find("void fragment()") - at):
		return SH.material("hm_heat")
	if not had.has(code):
		had[code] = load("res://scripts/shader_ahead.gd").of(SH.film(code))
	var m := ShaderMaterial.new()
	m.shader = had[code]
	m.render_priority = 1      # (after what is see-through itself: a bat's wing)
	for u: Dictionary in (own as ShaderMaterial).shader.get_shader_uniform_list():
		var v = (own as ShaderMaterial).get_shader_parameter(u.name)
		if v != null:
			m.set_shader_parameter(u.name, v)
	return m


# One triangle of a mesh, laid out as the whole is: enough for the engine to get its shader ready.
static func _scrap(whole: Mesh) -> ArrayMesh:
	var arr := whole.surface_get_arrays(0)
	return _some(whole, arr, (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(0, 3) if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array([0, 1, 2]))


# The plain round head they are fitted to: horn_mill.gd draws the same one in iron.
static func head() -> PackedVector3Array:
	var hull := PackedVector3Array()
	for i in 9:
		for j in 16:
			var th := PI * i / 8.0
			var a := TAU * j / 16.0
			hull.append(Vector3(sin(th) * cos(a) * 0.105, 0.16 + cos(th) * 0.135, sin(th) * sin(a) * 0.12))
	return hull


static func _thinned(n: Node3D) -> Node3D:
	var both := {}
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var own := mi.material_override
		if not both.has(own):
			both[own] = _both_sides(own)
		mi.material_override = both[own]
		var full := mi.mesh as ArrayMesh
		if full != null and full.get_surface_count() == 1:
			mi.mesh = _light(full, LIGHT * (1 if mi.name.begins_with("HornL") or mi.name.begins_with("HornR") else 2))
	return n


# The same material, drawn on the back too: on a stand the open foot of a horn can be seen, which hair and head hide on a demon, and with so few
# triangles one here and there shows its back. (A copy: the Wardrobe's own stays as it is.)
static func _both_sides(own: Material) -> Material:
	var had := own as ShaderMaterial
	if had == null or "cull_disabled" in had.shader.code:
		return own
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = had.shader.code.replace("render_mode ", "render_mode cull_disabled, ")
	m.render_priority = had.render_priority
	for u: Dictionary in had.shader.get_shader_uniform_list():
		var v = had.get_shader_parameter(u.name)
		if v != null:
			m.set_shader_parameter(u.name, v)
	return m


# The same surface with fewer triangles: some of its corners, each as it was, so whatever its shader reads there is still right.
static func _light(full: ArrayMesh, want: int) -> ArrayMesh:
	var arr := full.surface_get_arrays(0)
	if arr[Mesh.ARRAY_INDEX] == null or (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= want * 3:
		return full
	var few := PackedInt32Array()
	var goal := want * 3
	for go in 2:
		var st := SurfaceTool.new()
		st.create_from(full, 0)
		few = st.generate_lod(0.05, goal)
		if few.size() > want * 4:    # (cut stones share no corners, so nothing can be merged: the biggest of them, then; and a croissant can do without its flakes)
			few = _biggest(_pieces(arr, few), want)
			break
		# (what is long but thin went altogether: a scorpion's sting. Back it comes, as plain as can be)
		var left := {}
		for i in few:
			left[i] = true
		var gone := _pieces(arr, arr[Mesh.ARRAY_INDEX]).filter(func(e: Array) -> bool: return e[2] > LONG and not Array(e[1]).any(func(i: int) -> bool: return left.has(i)))
		gone.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
		var back := PackedInt32Array()
		for e: Array in gone:
			var piece: PackedInt32Array = e[1]
			if piece.size() > 60 * 3:
				var one := arr.duplicate()
				one[Mesh.ARRAY_INDEX] = piece
				st.clear()
				st.create_from_arrays(one)
				piece = st.generate_lod(0.05, 60 * 3)
			if back.size() + piece.size() <= want * 0.6:
				back.append_array(piece)
		few.append_array(back)
		if back.is_empty() or few.size() <= want * 3:
			break
		goal = want * 3 - back.size()      # (once more, with room for that)
	return full if few.is_empty() else _some(full, arr, few)


# Of a mesh's separate pieces the biggest, and as many more, the biggest first, as `want` triangles allow.
static func _biggest(pieces: Array, want: int) -> PackedInt32Array:
	pieces.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out := PackedInt32Array()
	for e: Array in pieces:
		if out.is_empty() or out.size() + e[1].size() <= want * 3:
			out.append_array(e[1])
	return out


# The separate pieces these triangles of a mesh make: [[area, triangles, how long], ...]
static func _pieces(arr: Array, index: PackedInt32Array) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var at := {}                 # a place -> its number
	var id := PackedInt32Array()
	var up := PackedInt32Array()  # which place a place hangs on: those of one piece end at the same one
	for p in v:
		var key := p.snapped(Vector3.ONE * 0.00002)
		if not at.has(key):
			at[key] = up.size()
			up.append(up.size())
		id.append(at[key])
	var top := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for t in range(0, index.size(), 3):
		for e in 2:
			up[top.call(id[index[t + e]])] = top.call(id[index[t + e + 1]])
	var out := {}
	for t in range(0, index.size(), 3):
		var r: int = top.call(id[index[t]])
		if not out.has(r):
			out[r] = [0.0, PackedInt32Array(), AABB(v[index[t]], Vector3.ZERO)]
		out[r][0] += (v[index[t + 1]] - v[index[t]]).cross(v[index[t + 2]] - v[index[t]]).length()
		for e in 3:
			out[r][1].append(index[t + e])
			out[r][2] = (out[r][2] as AABB).expand(v[index[t + e]])
	return out.values().map(func(e: Array) -> Array: return [e[0], e[1], (e[2] as AABB).size.length()])


# Only these triangles of a mesh (arr: its arrays), and of its corners only theirs.
static func _some(full: Mesh, arr: Array, few: PackedInt32Array) -> ArrayMesh:
	var to := {}
	var from := PackedInt32Array()
	var index := PackedInt32Array()
	for i in few:
		if not to.has(i):
			to[i] = from.size()
			from.append(i)
		index.append(to[i])
	var count: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for a in Mesh.ARRAY_MAX:
		if arr[a] == null or a == Mesh.ARRAY_INDEX:
			continue
		var each: int = arr[a].size() / count      # (four numbers for a tangent, a CUSTOM0)
		var row = arr[a].duplicate()
		row.resize(from.size() * each)
		for i in from.size():
			for e in each:
				row[i * each + e] = arr[a][from[i] * each + e]
		out[a] = row
	out[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	var custom: int = full.surface_get_format(0)
	var keep := 0
	for c in 4:      # (how the CUSTOM arrays are packed: the rest of the format follows from what is there)
		keep |= custom & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, keep)
	mesh.surface_set_material(0, full.surface_get_material(0))
	mesh.custom_aabb = full.custom_aabb if full is ArrayMesh else AABB()
	return mesh
