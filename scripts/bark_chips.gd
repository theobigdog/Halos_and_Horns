# The loose chips lying on a "Playground bark chips" ground block (a map builder's note, Dec 22, with a picture of a
# playground's floor). The surface itself, three deep, is painted by ground_block.gd's shader (`chips_top`); these are the
# ones on top that catch the light and stand up a little at the edges, a couple of centimetres at most. Placed with a seed
# from the block's size, like every ground block's extras. None on Low graphics, where the painted ones do.
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")

const PER_M2 := [0.0, 8.0, 24.0]      # by graphics quality
const MOST := [0, 320, 1100]          # (16 triangles each: a big block thins out)
const COLORS := [Color(0.72, 0.55, 0.37), Color(0.8, 0.62, 0.4), Color(0.88, 0.77, 0.59), Color(0.76, 0.57, 0.35),
		Color(0.6, 0.43, 0.28), Color(0.64, 0.58, 0.5), Color(0.84, 0.69, 0.48), Color(0.43, 0.29, 0.19)]

static var _mesh: ArrayMesh
static var _mats := {}    # colour -> material
static var _made := {}    # size|quality -> MultiMesh


static func extras(sz: Vector3, q: int, color := Color.WHITE) -> Array:
	q = clampi(q, 0, 2)
	var n := mini(int(sz.x * sz.z * PER_M2[q]), MOST[q])
	if n < 1:
		return []
	var key := "%.3f|%.3f|%.3f|%d" % [sz.x, sz.y, sz.z, q]
	if not _made.has(key):
		if _made.size() > 60:   # (a block pulled about makes one a step)
			_made.erase(_made.keys()[0])
		_made[key] = _scatter(sz, n)
	return [[_made[key], _mat(color), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF]]


static func _scatter(sz: Vector3, n: int) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bark_chips|%.2f|%.2f|%.2f" % [sz.x, sz.y, sz.z])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _chip()
	mm.instance_count = n
	var to = load("res://scripts/multi_fill.gd").of(mm)
	for i in n:
		var at := Vector3(rng.randf_range(-0.5, 0.5) * maxf(sz.x - 0.14, 0.0), sz.y, rng.randf_range(-0.5, 0.5) * maxf(sz.z - 0.14, 0.0))
		var turn := rng.randf() * TAU
		var way := rng.randf() * TAU
		var tip := rng.randf() * rng.randf() * 0.42                 # (most lie nearly flat)
		var s := Vector3(rng.randf_range(0.7, 1.55), rng.randf_range(0.7, 1.3), rng.randf_range(0.7, 1.45))
		var b := Basis(Vector3(cos(way), 0, sin(way)), tip) * Basis(Vector3.UP, turn).scaled(s)
		at.y += sin(tip) * 0.008
		var v := rng.randf_range(0.86, 1.1)
		to.set_instance_transform(i, Transform3D(b, at))
		to.set_instance_color(i, (COLORS[rng.randi() % COLORS.size()] as Color) * v)
	to.done()
	return mm


# One chip, 5 x 2 cm and 6 mm thick, a little bowed, its ends broken off on the slant and its foot in the ground: 16 triangles.
static func _chip() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var up := [Vector3(-0.026, 0.004, -0.008), Vector3(0.002, 0.0065, -0.0105), Vector3(0.022, 0.004, -0.009),
			Vector3(0.027, 0.0035, 0.008), Vector3(-0.001, 0.0068, 0.0102), Vector3(-0.021, 0.0045, 0.0095)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var nrm := (c - a).cross(b - a).normalized()
		for v: Vector3 in [a, b, c]:
			st.set_normal(nrm)
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(v.x * 9.0, v.z * 9.0 + v.y * 9.0))
			st.add_vertex(v)
	for q: Array in [[0, 1, 4, 5], [1, 2, 3, 4]]:
		tri.call(up[q[0]], up[q[1]], up[q[2]])
		tri.call(up[q[0]], up[q[2]], up[q[3]])
	for i in 6:
		var a: Vector3 = up[i]
		var b: Vector3 = up[(i + 1) % 6]
		var a0 := Vector3(a.x * 1.03, -0.004, a.z * 1.06)
		var b0 := Vector3(b.x * 1.03, -0.004, b.z * 1.06)
		tri.call(b, a, a0)
		tri.call(b, a0, b0)
	_mesh = st.commit()
	return _mesh


# (A block given a colour has its chips dyed too, as the painted ones are.)
static func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if not _mats.has(key):
		if _mats.size() > 60:
			_mats.clear()
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		Surfaces.apply(m, "wood")
		_mats[key] = m
	return _mats[key]
