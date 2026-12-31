# Ground blocks lying on the hills (Ted, Dec 2: "if I try to adjust the terrain at all, it just pulls up/down the
# green/brown earthy part, but my textures are just swallowed/ignored. Is there any way to make these more
# soil-type of structures go convex/concave along with the terrain manipulations, without distorting patterns
# with stretched out pixels?").
#
# On a map with land (terrain.gd), a ground block is no longer a rigid slab: it bends to the ground under it.
# Its mesh is cut along the land's own lines (every row and column of heights and the diagonal each square is
# split on), so each little piece sits inside one of the land's flat triangles, and every corner is lifted by
# how much higher the land is there than under the block's middle (where its "pos" is measured: Creative moves
# pieces by the ground's change there). So the block's top lies exactly as far over the land everywhere as it
# did on flat ground: hills can't poke through it and it never floats.
#
# The pattern doesn't stretch: the block's material gets `draped` on, and the shader then paints the top from
# three directions (straight down, and from the two sides) blended by how the surface faces (triplanar), so a
# steep bank shows stones and soil at their true size instead of smeared down the slope. The original (unbent)
# normal rides in the vertex colour so the shader still knows top from side.
#
# What it walks on is the bent mesh itself (a trimesh), and the block's extras (tufts, stones, plants, edging
# pieces) are lifted the same way. A block tipped on its side, or a map with no land, is left as it is.
#
# All of it hangs on the piece, where it stands and the land, and on nothing else: a map's own pieces keep it by that (`_laid`;
# on disk too, map_cache.gd), so a round on a map played before bends nothing (Dec 25).
extends RefCounted

const Terrain = preload("res://scripts/terrain.gd")

static var _h_src := ""
static var _h := PackedFloat32Array()
static var _mats := {}    # material instance id -> its draped copy
# What a piece came to on its land, once (`ground`'s key: MapCache.key, the piece whole, its place, the land, the graphics
# settings) -> {"block": its bent mesh, "floor": the shape walked on, "solid": see _solid_of, a child's number: its lifted mesh}.
# Shared by every copy, as a block's own meshes on flat ground are (GroundBlock._meshes, _extras): nobody changes them in place.
static var _laid := {}
const LAID_MOST := 600    # (a map edited and tried again and again)


# The land's heights (unpacked once per shape of the land, not once per block).
static func heights(t: Dictionary) -> PackedFloat32Array:
	var src := str(t.get("h", ""))
	if src != _h_src:
		_h_src = src
		_h = Terrain.unpack(t)
	return _h


# Bend a ground block (GroundBlock.from_piece's node) placed at `xf` onto the land `t`. `key`: all that decides how it comes out,
# to keep it by (map_pieces.gd make); "" for one being moved about in Creative.
static func ground(root: Node3D, xf: Transform3D, t: Dictionary, key := "") -> void:
	if t.is_empty() or not Terrain.valid(t) or (xf.basis * Vector3.UP).normalized().y < 0.9:   # (tipped over: no top to lie on the land)
		if root.has_meta("privacy") and root.get_node("Body").get_child_count() == 0:   # (GroundBlock.from_piece `later`: left to us)
			load("res://scripts/privacy_fence.gd").lay(root, Callable())
		return
	var h := heights(t)
	var base := Terrain.height_at(t, h, xf.origin.x, xf.origin.z)
	var inv := xf.basis.inverse()
	var lift := func(world: Vector3) -> Vector3:   # (how far to move a local point, in local axes)
		return inv * Vector3(0.0, Terrain.height_at(t, h, world.x, world.z) - base, 0.0)
	root.set_meta("drape_base", base)   # (ground_mix.gd: how far its top stands over the land)
	var info: Dictionary = root.get_meta("gmix", {})
	var top: float = (info["size"] as Vector3).y if info.has("size") else 0.3
	_off = clampf((xf.origin.y + top - base + 0.5) / 3.0, 0.0, 1.0)
	var keeps := key != "" and not root.has_meta("privacy")
	var had: Dictionary = _laid.get(key, {}) if keeps else {}
	var now := {}
	var block := root.get_node_or_null("Block") as MeshInstance3D
	if block and block.mesh:
		var bent: ArrayMesh = had["block"] if had.has("block") else _bend(block.mesh as ArrayMesh, xf, t, h, base)
		if bent:
			block.mesh = bent
			root.set_meta("drape_t", t)    # (GroundBlock.square_sides: the land it was bent over, and where)
			root.set_meta("drape_xf", xf)
			block.material_override = _draped_mat(block.material_override)
			var body := root.get_node_or_null("Body") as StaticBody3D
			if body:
				for c in body.get_children():
					c.free()
				var cs := CollisionShape3D.new()
				cs.shape = had["floor"] if had.has("floor") else bent.create_trimesh_shape()
				body.add_child(cs)
				now["floor"] = cs.shape
			now["block"] = bent
	var cloud := root.get_node_or_null("Cloud") as MeshInstance3D
	if cloud != null:   # (a walk-through cloud is one box: it leans with the land instead, cloud_bank.gd)
		load("res://scripts/cloud_bank.gd").lie(cloud, func(p: Vector3) -> float: return (lift.call(xf * p) as Vector3).y)
	if had.has("solid"):
		_solid_again(root, had["solid"])
	elif root.has_node("Guard"):   # (a row of houses: what it is solid as goes up and down with them)
		load("res://scripts/border_solids.gd").lift(root, func(p: Vector3) -> Vector3: return lift.call(xf * p))
	if root.has_meta("privacy"):   # (a privacy fence stands on the land post by post, solid and all: built again)
		load("res://scripts/privacy_fence.gd").lay(root, func(x: float, z: float) -> float: return (lift.call(xf * Vector3(x, 0.0, z)) as Vector3).y)
		return
	if root.has_meta("run") and not had.has("solid"):   # (an edging or a border: one level box or a few were what you bump into, however the land runs)
		load("res://scripts/border_solids.gd").lie(root, func(p: Vector3) -> Vector3: return lift.call(xf * p))
	if keeps and not had.has("solid") and (root.has_meta("run") or root.has_node("Guard")):
		now["solid"] = _solid_of(root)
	# the extras: each thing lifted by the land under it (not bent: a stone stays a stone)
	for c in root.get_children():
		if had.has(c.get_index()):
			c.set("multimesh" if c is MultiMeshInstance3D else "mesh", had[c.get_index()])
		elif c is MultiMeshInstance3D:
			var src: MultiMesh = (c as MultiMeshInstance3D).multimesh
			if src == null:
				continue
			# (a copy: the extras are shared between blocks of one size)
			var mm := MultiMesh.new()
			mm.transform_format = src.transform_format
			mm.use_colors = src.use_colors
			mm.use_custom_data = src.use_custom_data
			mm.mesh = src.mesh
			mm.instance_count = src.instance_count
			var b: PackedFloat32Array = load("res://scripts/multi_fill.gd").numbers(src)
			var step := b.size() / maxi(mm.instance_count, 1)
			for o in range(0, b.size(), maxi(step, 1)):
				var at := Vector3(b[o + 3], b[o + 7], b[o + 11])
				at += lift.call(xf * at)
				b[o + 3] = at.x
				b[o + 7] = at.y
				b[o + 11] = at.z
			if not b.is_empty():
				mm.buffer = b
			(c as MultiMeshInstance3D).multimesh = mm
			now[c.get_index()] = mm
		elif c is MeshInstance3D and c.name != "Block":
			var mi := c as MeshInstance3D
			var am := mi.mesh as ArrayMesh
			if am == null:
				continue
			# (a long one, such as a hedge or a row of logs, follows the land along its length)
			var out := ArrayMesh.new()
			for s in am.get_surface_count():
				var arr := am.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for k in v.size():
					var w: Vector3 = xf * (mi.transform * v[k])
					v[k] += mi.transform.basis.inverse() * (lift.call(w) as Vector3)
				arr[Mesh.ARRAY_VERTEX] = v
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				out.surface_set_material(s, am.surface_get_material(s))
			mi.mesh = out
			now[c.get_index()] = out
	if keeps and had.is_empty() and not now.is_empty():
		if _laid.size() >= LAID_MOST:
			_laid.clear()
		_laid[key] = now


# What a border is solid as once it lies on the land (border_solids.gd): per body its shapes, [name, shape, place, what is noted on
# it] each, and the same put back.
static func _solid_of(root: Node3D) -> Dictionary:
	var out := {}
	for n in ["Body", "Guard"]:
		if not root.has_node(n):
			continue
		var all := []
		for cs: CollisionShape3D in root.get_node(n).get_children():
			var noted := {}
			for m in cs.get_meta_list():
				noted[str(m)] = cs.get_meta(m)
			all.append(["" if str(cs.name).begins_with("@") else str(cs.name), cs.shape, cs.transform, noted])
		out[n] = all
	return out


static func _solid_again(root: Node3D, solid: Dictionary) -> void:
	for n: String in solid:
		var body := root.get_node(n)
		for c in body.get_children():
			c.free()
		for e: Array in solid[n]:
			var cs := CollisionShape3D.new()
			if e[0] != "":
				cs.name = e[0]
			cs.shape = e[1]
			cs.transform = e[2]
			for m: String in e[3]:
				cs.set_meta(m, e[3][m])
			body.add_child(cs)


static func _draped_mat(m: Material) -> Material:
	if not (m is ShaderMaterial):
		return m
	var id := m.get_instance_id()
	if not _mats.has(id):
		if _mats.size() > 256:
			_mats.clear()
		var d := (m as ShaderMaterial).duplicate() as ShaderMaterial
		d.set_shader_parameter("draped", true)
		_mats[id] = d
	return _mats[id]


# ---- cutting the mesh along the land's lines ----

# The vertices being cut: local position, world x/z, normal, uv, uv2.
static var _p := PackedVector3Array()
static var _w := PackedVector2Array()
static var _n := PackedVector3Array()
static var _u := PackedVector2Array()
static var _u2 := PackedVector2Array()
static var _o := 0.0
static var _step := 1.0
static var _off := 1.0 / 6.0   # COLOR.a: how far the top stands over the land, (metres + 0.5) / 3 (the shader's own_off)


static func _bend(mesh: ArrayMesh, xf: Transform3D, t: Dictionary, h: PackedFloat32Array, base: float) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	var arr := mesh.surface_get_arrays(0)
	var src_v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var src_n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var src_u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var src_u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(src_v.size())
		for k in src_v.size():
			idx[k] = k
	var n := int(t["n"])
	_step = float(t["step"])
	_o = -(n - 1) * _step * 0.5
	_p = PackedVector3Array()
	_w = PackedVector2Array()
	_n = PackedVector3Array()
	_u = PackedVector2Array()
	_u2 = PackedVector2Array()
	var polys := []
	for f in range(0, idx.size() - 2, 3):
		var fn := src_n[idx[f]] + src_n[idx[f + 1]] + src_n[idx[f + 2]]
		if fn.y < -0.5 * fn.length():
			continue   # (the underside: down in the land, never seen)
		var poly := PackedInt32Array()
		for c in 3:
			var k := idx[f + c]
			var wv := xf * src_v[k]
			_p.append(src_v[k])
			_w.append(Vector2(wv.x, wv.z))
			_n.append(src_n[k])
			_u.append(src_u[k] if k < src_u.size() else Vector2.ZERO)
			_u2.append(src_u2[k] if k < src_u2.size() else Vector2.ZERO)
			poly.append(_p.size() - 1)
		polys.append(poly)
	for fam in 3:
		polys = _cut(polys, fam)
	# lift every corner by the land under it, and tilt its normal with the land
	var basis := xf.basis
	var inv := basis.inverse()
	var lifted := PackedVector3Array()
	lifted.resize(_p.size())
	var normals := PackedVector3Array()
	normals.resize(_p.size())
	for k in _p.size():
		var wx := _w[k].x
		var wz := _w[k].y
		lifted[k] = _p[k] + inv * Vector3(0.0, Terrain.height_at(t, h, wx, wz) - base, 0.0)
		var g := _grad(t, h, n, wx, wz)
		var wn: Vector3 = basis * _n[k]
		normals[k] = (inv * Vector3(wn.x - g.x * wn.y, wn.y, wn.z - g.y * wn.y)).normalized()
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	var ou2 := PackedVector2Array()
	var oc := PackedColorArray()
	for p in polys:
		var poly: PackedInt32Array = p
		for c in range(1, poly.size() - 1):
			for k in [poly[0], poly[c], poly[c + 1]]:
				ov.append(lifted[k])
				on.append(normals[k])
				ou.append(_u[k])
				ou2.append(_u2[k])
				var bn := _n[k]
				oc.append(Color(bn.x * 0.5 + 0.5, bn.y * 0.5 + 0.5, bn.z * 0.5 + 0.5, _off))
	if ov.is_empty():
		return null
	var out_arr := []
	out_arr.resize(Mesh.ARRAY_MAX)
	out_arr[Mesh.ARRAY_VERTEX] = ov
	out_arr[Mesh.ARRAY_NORMAL] = on
	out_arr[Mesh.ARRAY_TEX_UV] = ou
	out_arr[Mesh.ARRAY_TEX_UV2] = ou2
	out_arr[Mesh.ARRAY_COLOR] = oc
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arr)
	_p = PackedVector3Array()
	_w = PackedVector2Array()
	_n = PackedVector3Array()
	_u = PackedVector2Array()
	_u2 = PackedVector2Array()
	return out


# The land's slope (rise per metre along x and z) at (x, z), smoothed as the land's own normals are: the
# corners' slopes mixed across the same triangle height_at uses.
static func _grad(t: Dictionary, h: PackedFloat32Array, n: int, x: float, z: float) -> Vector2:
	var fx := clampf((x - _o) / _step, 0.0, n - 1.001)
	var fz := clampf((z - _o) / _step, 0.0, n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var g00 := _corner_grad(h, n, i, j)
	var g10 := _corner_grad(h, n, i + 1, j)
	var g01 := _corner_grad(h, n, i, j + 1)
	var g11 := _corner_grad(h, n, i + 1, j + 1)
	if u >= v:
		return g00 + (g10 - g00) * u + (g11 - g10) * v
	return g00 + (g11 - g01) * u + (g01 - g00) * v


static func _corner_grad(h: PackedFloat32Array, n: int, i: int, j: int) -> Vector2:
	var a := j * n + i
	var hl := h[a - 1] if i > 0 else h[a]
	var hr := h[a + 1] if i < n - 1 else h[a]
	var hb := h[a - n] if j > 0 else h[a]
	var hf := h[a + n] if j < n - 1 else h[a]
	return Vector2((hr - hl) / (2.0 * _step), (hf - hb) / (2.0 * _step))


# Which side of a family of lines a vertex is on: 0 the columns of heights, 1 the rows, 2 the diagonals.
static func _f(k: int, fam: int) -> float:
	var fx := (_w[k].x - _o) / _step
	var fz := (_w[k].y - _o) / _step
	return fx if fam == 0 else (fz if fam == 1 else fx - fz)


static func _cut(polys: Array, fam: int) -> Array:
	var out := []
	for p in polys:
		var rest: PackedInt32Array = p
		var lo := INF
		var hi := -INF
		for k in rest:
			var f := _f(k, fam)
			lo = minf(lo, f)
			hi = maxf(hi, f)
		var c := floorf(lo) + 1.0
		while c < hi - 0.0001:
			if c > lo + 0.0001:
				var parts := _split(rest, fam, c)
				if (parts[0] as PackedInt32Array).size() >= 3:
					out.append(parts[0])
				rest = parts[1]
			c += 1.0
		if rest.size() >= 3:
			out.append(rest)
	return out


# A convex polygon cut by the line f = c: [the part below, the part above].
static func _split(poly: PackedInt32Array, fam: int, c: float) -> Array:
	var below := PackedInt32Array()
	var above := PackedInt32Array()
	var m := poly.size()
	for a in m:
		var ka := poly[a]
		var kb := poly[(a + 1) % m]
		var fa := _f(ka, fam) - c
		var fb := _f(kb, fam) - c
		if fa <= 0.00001:
			below.append(ka)
		if fa >= -0.00001:
			above.append(ka)
		if (fa < -0.00001 and fb > 0.00001) or (fa > 0.00001 and fb < -0.00001):
			var k := _between(ka, kb, fam, c)
			below.append(k)
			above.append(k)
	return [below, above]


# A new vertex part way from a to b (worked out the same way whichever way round the edge is met, so the two
# triangles either side of an edge get exactly the same point: no hairline cracks).
static func _between(a: int, b: int, fam: int, c: float) -> int:
	var pa := _p[a]
	var pb := _p[b]
	if pb.x < pa.x or (pb.x == pa.x and (pb.y < pa.y or (pb.y == pa.y and pb.z < pa.z))):
		var tmp := a
		a = b
		b = tmp
	var fa := _f(a, fam) - c
	var s := fa / (fa - (_f(b, fam) - c))
	_p.append(_p[a].lerp(_p[b], s))
	_w.append(_w[a].lerp(_w[b], s))
	_n.append(_n[a].lerp(_n[b], s).normalized())
	_u.append(_u[a].lerp(_u[b], s))
	_u2.append(_u2[a].lerp(_u2[b], s))
	return _p.size() - 1
