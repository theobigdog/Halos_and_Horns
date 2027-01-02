# The Valkyrie's over-fit: over_fit.gd for her skirts, but it stands back where the top she is worn with has an over-garment of its
# own that hangs over the lower (Friskers' apron, the Snow Angel's coat, the other long coats). Those are fitted over her skirts as
# built; if hers were then pushed out over them too, the two went through each other. Under such a garment her skirts also take its
# bone weights, so they swing with it: on her own, freer ones, the front panel came out through it on the run.
extends "res://scripts/tall/over_fit.gd"

const OverFit = preload("res://scripts/tall/over_fit.gd")
const LOOSE := ["Valk_Skirt", "Valk_Scales"]   # what hangs free
const TOP := 1.34                              # only what hangs under this counts
const FRONT := Vector2(0.72, 0.98)             # her front panel's edge (radians from straight ahead)

static var _swung := {}


static func put(sk: Skeleton3D, own_meshes: Array, own_prefix: String, hang: float) -> void:
	var f := new()
	f.name = own_prefix + "OverFit"
	f.own = PackedStringArray(own_meshes)
	f.prefix = own_prefix
	f.hang_from = hang
	sk.add_child(f)


func _ready() -> void:
	for n in get_parent().get_children():
		if n != self and is_instance_of(n, OverFit):
			if enabled:
				_swing_with(get_parent(), n.own)
			return
	super()


# Her skirts with the weights of the garment over them (`names`), fading to their own past its sides.
static func _swing_with(sk: Skeleton3D, names: PackedStringArray) -> void:
	var over := []
	for n in names:
		var mi := sk.get_node_or_null(NodePath(n)) as MeshInstance3D
		if mi != null and mi.mesh != null:
			over.append(mi)
	var map := {}
	for n: String in LOOSE:
		var mi := sk.get_node_or_null(n) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		# (by the garment's name: its mesh changes when it is fitted, its weights don't; the panel bones' numbers are the skeleton's)
		var key := "%d:%s:%d" % [mi.mesh.get_instance_id(), ",".join(names), sk.find_bone("coat.fl")]
		if not _swung.has(key):
			if map.is_empty():
				map = _weight_map(over)
			_swung[key] = _reweighted(mi.mesh, map)
		mi.mesh = _swung[key]


# The garment's weights in bins of angle and height: {"w": {bone: grid}, "k": how far each angle follows it}.
static func _weight_map(over: Array) -> Dictionary:
	var ny := _ny()
	var w := {}
	var count := PackedFloat32Array()
	count.resize(NA * ny)
	for mi: MeshInstance3D in over:
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(v.size(), 1)
			for i in v.size():
				if v[i].y < Y0 or v[i].y > TOP:
					continue
				var b := _bin(v[i])
				var at := b.x * ny + b.y
				count[at] += 1.0
				for j in per:
					var x := ws[i * per + j]
					if x > 0.0:
						if not w.has(bones[i * per + j]):
							var g := PackedFloat32Array()
							g.resize(NA * ny)
							w[bones[i * per + j]] = g
						w[bones[i * per + j]][at] += x
	# every bin takes the nearest filled one above it in its column (below the hem too), the top ones the first below
	var src := PackedInt32Array()
	src.resize(NA * ny)
	src.fill(-1)
	var has := PackedFloat32Array()
	has.resize(NA)
	for a in NA:
		var from := -1
		for y in range(ny - 1, -1, -1):
			if count[a * ny + y] > 0.0:
				from = a * ny + y
				if has[a] == 0.0:
					has[a] = 1.0
					for up in range(y, ny):
						src[a * ny + up] = from
			src[a * ny + y] = from if from >= 0 else src[a * ny + y]
	# (a column it skips, and two past its sides, take the nearest column's)
	var col := PackedInt32Array()
	col.resize(NA)
	for a in NA:
		col[a] = -1
		for d: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
			if has[posmod(a + d, NA)] > 0.0:
				col[a] = posmod(a + d, NA)
				break
	var out := {}
	for bone in w:
		var g := PackedFloat32Array()
		g.resize(NA * ny)
		for a in NA:
			if col[a] < 0:
				continue
			for y in ny:
				var i := src[col[a] * ny + y]
				g[a * ny + y] = w[bone][i] / count[i]
		out[bone] = _blur(g, ny, 1, 1)
	var k := PackedFloat32Array()
	k.resize(NA * ny)
	for a in NA:
		for y in ny:
			k[a * ny + y] = has[a]
	k = _blur(_dilate(k, ny, 3, 0), ny, 1, 0)
	# (a coat open down the front: her front panel hangs in the opening, over her legs, and keeps its own swing)
	if has[0] == 0.0 or has[NA - 1] == 0.0:
		for a in NA:
			var ang := absf(wrapf((a + 0.5) / NA * TAU, -PI, PI))
			for y in ny:
				k[a * ny + y] *= smoothstep(FRONT.x, FRONT.y, ang)
	return {"w": out, "k": k}


static func _reweighted(m: Mesh, map: Dictionary) -> Mesh:
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / maxi(v.size(), 1)
		for i in v.size():
			var k := clampf(_at(map["k"], v[i]), 0.0, 1.0)
			if k < 0.001:
				continue
			var sum := {}
			for j in per:
				sum[bones[i * per + j]] = float(sum.get(bones[i * per + j], 0.0)) + ws[i * per + j] * (1.0 - k)
			var theirs := 0.0
			var got := {}
			for bone in map["w"]:
				got[bone] = _at(map["w"][bone], v[i])
				theirs += got[bone]
			if theirs < 0.001:
				continue
			for bone in got:
				sum[bone] = float(sum.get(bone, 0.0)) + got[bone] / theirs * k
			var order := sum.keys()
			order.sort_custom(func(a, b) -> bool: return sum[a] > sum[b])
			var total := 0.0
			for j in mini(per, order.size()):
				total += sum[order[j]]
			for j in per:
				bones[i * per + j] = order[j] if j < order.size() else 0
				ws[i * per + j] = sum[order[j]] / total if j < order.size() else 0.0
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = ws
		var flags: int = m.surface_get_format(s) & ((0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE) | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.add_surface_from_arrays(m.surface_get_primitive_type(s), arr, [], {}, flags)
		if m.surface_get_material(s) != null:
			out.surface_set_material(s, m.surface_get_material(s))
	return out
