# Winter things you can be (Dec 23 2026): four wrapped presents, each its own paper and its own bow, and a wooden sled.
# Laid out as sports_props.gd; the shapes are in winter_shapes.gd. A present is one mesh of one material (winter_shaders.gd "trim":
# paper, ribbon, card and cord); the sled is fine_kit.gd's wood, steel and rope.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var Shapes: GDScript:
	get:
		if Shapes == null:
			Shapes = load("res://scripts/winter_shapes.gd")
		return Shapes
const Mats = preload("res://scripts/winter_shaders.gd")

# id: [label, size, its palette sections]   (nothing under about 0.15 m2 seen from the side: prop_library.gd SMALL)
const SPECS := {
	"winter_present_box": ["Present (red, gold ribbon)", Vector3(0.62, 0.66, 0.62), ["Decorations", "Party"]],
	"winter_present_tall": ["Present (tall, green)", Vector3(0.44, 0.94, 0.44), ["Decorations", "Party"]],
	"winter_present_flat": ["Present (flat, blue)", Vector3(0.9, 0.36, 0.64), ["Decorations", "Party"]],
	"winter_present_round": ["Present (round hatbox)", Vector3(0.62, 0.5, 0.62), ["Decorations", "Party"]],
	"winter_sled": ["Wooden sled", Vector3(0.62, 0.46, 1.36), ["Decorations", "Playground"]],
}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(id: String) -> Array:
	return (SPECS[id][2] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": "Decorations", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static var _cache := {}   # id -> [[bucket, mesh], ...], how it is moved to stand on the ground


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = _put_together(id)
	var root := Node3D.new()
	for e: Array in _cache[id][0]:
		var mi := MeshInstance3D.new()
		mi.name = "m_" + str(e[0])
		mi.mesh = e[1]
		mi.position = _cache[id][1]
		if e[0] == "trim":
			mi.material_override = Mats.material("trim")
			mi.set_meta("clean", true)   # (no dirt over paper and satin; snow still settles)
		else:
			mi.material_override = FK.material(e[0])
			FK.dress(mi, e[0])
		root.add_child(mi)
	return root


static func _put_together(id: String) -> Array:
	var k: Dictionary = Shapes.sled() if id == "winter_sled" else {"trim": Shapes.present(id)}
	var out := []
	var box := AABB()
	for n: String in k:
		var mesh: ArrayMesh = k[n].mesh()
		box = mesh.get_aabb() if out.is_empty() else box.merge(mesh.get_aabb())
		out.append([n, mesh])
	# (its foot on the ground; the sled centered too: a present's bow may lean, its box may not)
	return [out, Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) if id == "winter_sled" else Vector3(0, -box.position.y, 0), box.size]


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][2]
