# What a medieval street was missing beside the modern one's: its signs and its wagons. Models of our own (catalog ids "village/..."),
# so Creative gives them every look, a color and a size like any other model. This file is only the list and the glue:
#   village_signs.gd    six trade signs on wrought-iron brackets, a crossroads post, a notice board, a plank on a stake
#   village_wagons.gd   a covered wagon, a hay wagon, a broken-down cart
#   village_coach.gd    a noble coach
# Each has draw(id, k): k as fine_kit.gd's buckets (bucket name -> SurfaceTool), and may have material(bucket) for buckets of its own
# (its list of them: OWN; null: fine_kit's). Metres, front +z, the ground at y 0.
# What one bumps into is plain: k["solid"], triangles put there with box(), prism() and hull(). Nothing there: the mesh itself is solid.
extends RefCounted

const RM = preload("res://scripts/refined_models.gd")
const CP = preload("res://scripts/classic_props.gd")
const FK = preload("res://scripts/fine_kit.gd")
const Colors = preload("res://scripts/choir_colors.gd")

const TRADES := ["village/sign_tavern", "village/sign_cobbler", "village/sign_baker", "village/sign_smith", "village/sign_locksmith", "village/sign_fishmonger"]
const BUILDERS := {
	"village/sign_tavern": "_piece", "village/sign_cobbler": "_piece", "village/sign_baker": "_piece",
	"village/sign_smith": "_piece", "village/sign_locksmith": "_piece", "village/sign_fishmonger": "_piece",
	"village/sign_crossroads": "_piece", "village/sign_notice": "_piece", "village/sign_stake": "_piece",
	"village/wagon_covered": "_piece", "village/wagon_hay": "_piece", "village/wagon_coach": "_piece", "village/wagon_broken": "_piece",
}


static func artist(id: String) -> GDScript:
	if id == "village/wagon_coach":
		return load("res://scripts/village_coach.gd")
	return load("res://scripts/village_wagons.gd" if id.begins_with("village/wagon_") else "res://scripts/village_signs.gd")


static func material(id: String, bucket: String) -> Material:
	var own: Material = artist(id).material(bucket)
	return own if own != null else FK.material(bucket)


static func _piece(root: Node3D, id: String) -> void:
	var made: Array = RM._cached(id, _draw.bind(id))
	for e: Array in made[0]:
		var mi := RM._put(root, e[1], material(id, e[0]), (made[1] as PackedVector3Array).is_empty())
		mi.name = "m_" + str(e[0])
		FK.dress(mi, e[0])
		if Colors.has_model(id):
			mi.set_meta("colored_as", id)   # (Models.tint)
	if not (made[1] as PackedVector3Array).is_empty():
		root.set_meta("solid", made[1])
	root.set_meta("stood", true)   # (already in the middle of its footprint: _draw)


# [[[bucket, mesh], ...], what is solid]: drawn once, and stood in the middle of its footprint, its lowest point on the ground.
static func _draw(id: String) -> Array:
	var k := {"solid": PackedVector3Array()}
	artist(id).draw(id, k)
	var solid: PackedVector3Array = k["solid"]
	k.erase("solid")
	var names := k.keys()
	names.sort()
	var meshes := []
	var box := AABB()
	for b: String in names:
		var mesh: ArrayMesh = CP._end(k[b], true)
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		box = mesh.get_aabb() if meshes.is_empty() else box.merge(mesh.get_aabb())
		meshes.append([b, mesh])
	var shift := -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for e: Array in meshes:
		e[1] = _moved(e[1], shift)
	for i in solid.size():
		solid[i] += shift
	return [meshes, solid]


static func _moved(mesh: ArrayMesh, by: Vector3) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] += by
		arr[Mesh.ARRAY_VERTEX] = v
		var bits := 0
		for c in 4:   # (whatever a kit keeps in the custom channels stays in the format it had)
			bits |= mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, bits)
	return out


# How big it stands (the catalog's numbers are these).
static func built_size(id: String) -> Vector3:
	var box := AABB()
	var made: Array = RM._cached(id, _draw.bind(id))
	for i in (made[0] as Array).size():
		var b: AABB = (made[0][i][1] as ArrayMesh).get_aabb()
		box = b if i == 0 else box.merge(b)
	return box.size


# Every material of their own (fx_warmup.gd draws each once behind the menus; fine_kit's are there already).
static func materials() -> Array:
	var out := []
	for f: String in ["village_signs", "village_wagons", "village_coach"]:
		var a: GDScript = load("res://scripts/%s.gd" % f)
		out.append_array(a.OWN.map(func(b: String) -> Material: return a.material(b)))
	return out


# ---------------------------------------------------------------- what is solid

# A box: its middle, its size, how it is turned.
static func box(k: Dictionary, c: Vector3, s: Vector3, bas := Basis()) -> void:
	var h := s * 0.5
	hull(k, [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z)],
			[Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)], Transform3D(bas, c))


# A round thing (a wheel, a post) from a to b, n flat sides.
static func prism(k: Dictionary, a: Vector3, b: Vector3, r: float, n := 16) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var p := []
	var q := []
	for i in n:
		var o := (u * cos(TAU * i / n) + w * sin(TAU * i / n)) * r
		p.append(a + o)
		q.append(b + o)
	hull(k, p, q)


# Two rings of as many corners, one over the other: the sides between them and both ends shut (each ring flat and without dents).
static func hull(k: Dictionary, under: Array, over: Array, xf := Transform3D()) -> void:
	var out: PackedVector3Array = k["solid"]
	var n := under.size()
	for i in n:
		var j := (i + 1) % n
		for v: Vector3 in [under[i], over[i], over[j], under[i], over[j], under[j]]:
			out.append(xf * v)
		if i > 1:
			for v: Vector3 in [under[0], under[i - 1], under[i], over[0], over[i], over[i - 1]]:
				out.append(xf * v)
	k["solid"] = out
