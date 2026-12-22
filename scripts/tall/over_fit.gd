# OverFit (Dec 17, Ted's RL note: "Friskers' apron clips into a few dresses, such as the Rainbow Keeper's, Sun
# Priestess' and Tree-topper's ... Is there any way to avoid this?"): an over-garment (Friskers' apron: bib, skirt, belt)
# that sits OUTSIDE whatever another set's piece puts under it, instead of a fixed shape that a full skirt pokes through.
#
# A skin's piece adds one of these to the skeleton next to its meshes (`OverFit.attach(sk, own, prefix, hang_from)`).
# When the whole body is in the tree (every slot's pieces are on by then: characters.gd `_build_tall` adds head, upper,
# lower, then the body goes in), it measures the other meshes on the skeleton round an upright axis (rest positions,
# model space: every piece on one figure is built in the same space) in bins of height and angle, and pushes the own
# meshes' vertices straight out from the axis wherever they'd sit inside them:
#   - what's under: every MeshInstance3D straight under the skeleton not named with the piece's own `prefix` and not
#     reaching the head (AABB top under HEAD_Y: hair, faces and necks are the head's), sampled over its triangles (a
#     long panel with no vertices in between still counts);
#   - below `hang_from` the garment hangs free: it must clear the widest thing under it anywhere from there down to it
#     (cloth falls straight off a full skirt, it doesn't tuck back in under it);
#   - the push is spread (dilated, then blurred twice) so it is smooth, and never less than what's needed;
#   - normals and tangents go through the push's own Jacobian, so the shading follows the new shape. CUSTOM0 (the rest
#     position the skins' shaders paint from) is left as it is, so checks and stitching stay where they were.
# Over its own set's pieces (or any that already sit inside it) it changes nothing. The pushed meshes are kept per
# combination (static cache), so the same look again costs nothing. Rigid things on bone attachments aren't measured.
extends Node

const AXIS := Vector2(0.0, -0.015)    # (x, z) the upright axis everything is measured round
const Y0 := 0.45
const Y1 := 1.84
const DY := 0.02
const NA := 48                        # angle bins (7.5 degrees)
const MARGIN := 0.007                 # how far clear of what's under it the garment's inside stays
const HEAD_Y := 1.98                  # meshes reaching above this are the head's
const SAMPLE := 0.03                  # triangles longer than this are sampled inside, not just at their corners
const SPREAD_A := 2                   # blur radius in angle bins (twice, after a dilation twice as wide)
const SPREAD_Y := 2                   # in height bins

@export var own: PackedStringArray = PackedStringArray()   # the over-garment's meshes (names under the skeleton)
@export var prefix := ""                                   # the piece's own meshes' name prefix (never "under")
@export var hang_from := 1.3                               # below this the garment hangs free

static var _cache := {}
static var enabled := true            # (tools: false shows the garment as built)
static var last := {}                 # (tools: what the last fit found: "need" the deepest push, "bins" how many)


static func attach(sk: Skeleton3D, own_meshes: Array, own_prefix: String, hang := 1.3) -> void:
	var f := new()
	f.name = own_prefix + "OverFit"
	f.own = PackedStringArray(own_meshes)
	f.prefix = own_prefix
	f.hang_from = hang
	sk.add_child(f)


func _ready() -> void:
	var sk := get_parent() as Skeleton3D
	if sk == null or not enabled:
		return
	fit(sk, own, prefix, hang_from)


static func _ny() -> int:
	return int(ceil((Y1 - Y0) / DY))


static func _bin(p: Vector3) -> Vector2i:
	var d := Vector2(p.x, p.z) - AXIS
	var a := fposmod(atan2(d.x, d.y), TAU)    # 0 = straight ahead (+z), toward +x
	return Vector2i(int(a / TAU * NA) % NA, int((p.y - Y0) / DY))


static func _r(p: Vector3) -> float:
	return (Vector2(p.x, p.z) - AXIS).length()


# The other pieces' meshes under the skeleton (see the header), and the own ones by name.
static func _meshes(sk: Skeleton3D, own_names: PackedStringArray, own_prefix: String) -> Array:
	var mine := []
	var under := []
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.visible:
			continue
		if str(mi.name) in own_names:
			mine.append(mi)
		elif own_prefix != "" and str(mi.name).begins_with(own_prefix):
			continue
		elif mi.mesh.get_aabb().end.y < HEAD_Y and mi.transform.is_equal_approx(Transform3D.IDENTITY):
			under.append(mi)
	return [mine, under]


# How far out (from AXIS) the pieces under reach, per [angle][height] bin (-1: nothing there).
# (`want`: only the bins that matter, _wanted's; empty = all)
static func _under_reach(under: Array, want := PackedByteArray()) -> PackedFloat32Array:
	var ny := _ny()
	var out := PackedFloat32Array()
	out.resize(NA * ny)
	out.fill(-1.0)
	var s2 := SAMPLE * SAMPLE
	for mi: MeshInstance3D in under:
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx = PackedInt32Array(range(v.size()))
			# (only points a triangle uses: a piece cut out of a bigger mesh keeps the rest's, arms held out and all)
			var seen := PackedByteArray()
			seen.resize(v.size())
			for i in idx:
				if seen[i] == 0:
					seen[i] = 1
					_mark(out, v[i], ny, want)
			for t in idx.size() / 3:
				var a := v[idx[t * 3]]
				var b := v[idx[t * 3 + 1]]
				var c := v[idx[t * 3 + 2]]
				var l2 := maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a)))
				if l2 <= s2 or maxf(a.y, maxf(b.y, c.y)) < Y0 or minf(a.y, minf(b.y, c.y)) > Y1:
					continue
				var k := int(ceil(sqrt(l2) / SAMPLE))
				for i in k + 1:
					for j in k + 1 - i:
						_mark(out, a + (b - a) * (float(i) / k) + (c - a) * (float(j) / k), ny, want)
	return out


static func _mark(grid: PackedFloat32Array, p: Vector3, ny: int, want: PackedByteArray) -> void:
	if p.y < Y0 or p.y >= Y0 + ny * DY:
		return
	var b := _bin(p)
	var i := b.x * ny + b.y
	if want.is_empty() or want[i] != 0:
		grid[i] = maxf(grid[i], _r(p))


# How far in the garment's inside is per bin (INF: none of it there).
static func _inner(mine: Array) -> PackedFloat32Array:
	var ny := _ny()
	var inner := PackedFloat32Array()
	inner.resize(NA * ny)
	inner.fill(INF)
	for mi: MeshInstance3D in mine:
		for s in mi.mesh.get_surface_count():
			for p: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if p.y < Y0 or p.y >= Y0 + ny * DY:
					continue
				var b := _bin(p)
				inner[b.x * ny + b.y] = minf(inner[b.x * ny + b.y], _r(p))
	return inner


# The bins whose reach _push reads: the garment's own, and below hang everything in its column from its lowest bin up
# to hang (what it hangs from).
static func _wanted(inner: PackedFloat32Array, hang: float) -> PackedByteArray:
	var ny := _ny()
	var hy := clampi(int((hang - Y0) / DY), 0, ny - 1)
	var out := PackedByteArray()
	out.resize(NA * ny)
	for a in NA:
		var below := false
		for y in ny:
			var i := a * ny + y
			below = below or inner[i] < INF
			if inner[i] < INF or (below and y <= hy):
				out[i] = 1
	return out


# The push (m, outward from AXIS) per bin the garment needs, smoothed (see the header).
static func _push(mine: Array, reach: PackedFloat32Array, hang: float, margin := MARGIN,
		inner := PackedFloat32Array()) -> PackedFloat32Array:
	var ny := _ny()
	if inner.is_empty():
		inner = _inner(mine)
	# (below hang: the widest thing under it from there down)
	var hy := clampi(int((hang - Y0) / DY), 0, ny - 1)
	var need := PackedFloat32Array()
	need.resize(NA * ny)
	var deepest := 0.0
	var bins := 0
	for a in NA:
		var hung := -1.0
		for y in range(ny - 1, -1, -1):
			var i := a * ny + y
			var r := reach[i]
			if y <= hy:
				hung = maxf(hung, r)
				r = hung
			if r >= 0.0 and inner[i] < INF:
				need[i] = maxf(r + margin - inner[i], 0.0)
				if need[i] > 0.0:
					bins += 1
					deepest = maxf(deepest, need[i])
	last = {"need": deepest, "bins": bins}
	if bins == 0:
		return PackedFloat32Array()
	need = _dilate(need, ny, 2 * SPREAD_A, 2 * SPREAD_Y)
	for n in 2:
		need = _blur(need, ny, SPREAD_A, SPREAD_Y)
	return need


static func _dilate(g: PackedFloat32Array, ny: int, ra: int, ry: int) -> PackedFloat32Array:
	return _pass(_pass(g, ny, ra, true, true), ny, ry, false, true)


static func _blur(g: PackedFloat32Array, ny: int, ra: int, ry: int) -> PackedFloat32Array:
	return _pass(_pass(g, ny, ra, true, false), ny, ry, false, false)


# One direction of a box filter (both are separable): round in angle, held at the ends in height; the max of the box
# (dilate) or its mean (blur).
static func _pass(g: PackedFloat32Array, ny: int, r: int, along_a: bool, take_max: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(g.size())
	for a in NA:
		for y in ny:
			var m := 0.0
			for d in range(-r, r + 1):
				var v := g[posmod(a + d, NA) * ny + y] if along_a else g[a * ny + clampi(y + d, 0, ny - 1)]
				m = maxf(m, v) if take_max else m + v
			out[a * ny + y] = m if take_max else m / (2 * r + 1)
	return out


# The push at a point (bilinear between bin centres, round in angle).
static func _at(g: PackedFloat32Array, p: Vector3) -> float:
	var ny := _ny()
	var d := Vector2(p.x, p.z) - AXIS
	var fa := fposmod(atan2(d.x, d.y), TAU) / TAU * NA - 0.5
	var fy := clampf((p.y - Y0) / DY - 0.5, 0.0, ny - 1.0)
	var a0 := int(floor(fa))
	var y0 := mini(int(fy), ny - 2)
	var ta := fa - a0
	var ty := fy - y0
	var g00 := g[posmod(a0, NA) * ny + y0]
	var g10 := g[posmod(a0 + 1, NA) * ny + y0]
	var g01 := g[posmod(a0, NA) * ny + y0 + 1]
	var g11 := g[posmod(a0 + 1, NA) * ny + y0 + 1]
	return lerpf(lerpf(g00, g10, ta), lerpf(g01, g11, ta), ty)


static func _moved(g: PackedFloat32Array, p: Vector3) -> Vector3:
	if p.y < Y0 - DY or p.y > Y1 + DY:
		return p
	var d := Vector2(p.x, p.z) - AXIS
	if d.length() < 0.01:
		return p
	var u := d.normalized() * _at(g, p)
	return p + Vector3(u.x, 0.0, u.y)


static func _pushed_mesh(m: Mesh, g: PackedFloat32Array) -> Mesh:
	var out := ArrayMesh.new()
	var h := 0.002
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm = arr[Mesh.ARRAY_NORMAL]
		var tan = arr[Mesh.ARRAY_TANGENT]
		var nv := PackedVector3Array()
		nv.resize(v.size())
		for i in v.size():
			var p := v[i]
			nv[i] = _moved(g, p)
			if nv[i] == p:
				continue
			# (the push's Jacobian, by differences: normals by its inverse transpose, tangents by it)
			var jx := (_moved(g, p + Vector3(h, 0, 0)) - nv[i]) / h
			var jy := (_moved(g, p + Vector3(0, h, 0)) - nv[i]) / h
			var jz := (_moved(g, p + Vector3(0, 0, h)) - nv[i]) / h
			var j := Basis(jx, jy, jz)
			if nrm is PackedVector3Array and i < nrm.size():
				nrm[i] = (j.inverse().transposed() * nrm[i]).normalized()
			if tan is PackedFloat32Array and i * 4 + 3 < tan.size():
				var t := (j * Vector3(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2])).normalized()
				tan[i * 4] = t.x
				tan[i * 4 + 1] = t.y
				tan[i * 4 + 2] = t.z
		arr[Mesh.ARRAY_VERTEX] = nv
		if nrm is PackedVector3Array:
			arr[Mesh.ARRAY_NORMAL] = nrm
		if tan is PackedFloat32Array:
			arr[Mesh.ARRAY_TANGENT] = tan
		var flags: int = m.surface_get_format(s) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE)
		out.add_surface_from_arrays(m.surface_get_primitive_type(s), arr, [], {}, flags)
		var mat := m.surface_get_material(s)
		if mat != null:
			out.surface_set_material(s, mat)
	return out


# Fits the own meshes over what's under them on this skeleton (see the header). Returns how many meshes it changed.
static func fit(sk: Skeleton3D, own_names: PackedStringArray, own_prefix: String, hang := 1.3) -> int:
	var ms := _meshes(sk, own_names, own_prefix)
	var mine: Array = ms[0]
	var under: Array = ms[1]
	last = {"need": 0.0, "bins": 0}
	if mine.is_empty() or under.is_empty():
		return 0
	var key := PackedStringArray([str(hang)])
	for mi: MeshInstance3D in mine + under:
		key.append("%s:%d" % [mi.name, mi.mesh.get_instance_id()])
	var k := ",".join(key)
	if not _cache.has(k):
		var inner := _inner(mine)
		var g := _push(mine, _under_reach(under, _wanted(inner, hang)), hang, MARGIN, inner)
		var done := {}
		if not g.is_empty():
			for mi: MeshInstance3D in mine:
				done[str(mi.name)] = _pushed_mesh(mi.mesh, g)
		_cache[k] = [done, last.duplicate()]
	var got: Dictionary = _cache[k][0]
	last = _cache[k][1]
	for mi: MeshInstance3D in mine:
		if got.has(str(mi.name)):
			mi.mesh = got[str(mi.name)]
	return got.size()
