# Beach things you can be (Dec 23 2026: the map The Last Resort): a lounger, a surfboard in its stand, a swim ring with little wings, a
# cooler left ajar, a stack of towels, a beach bag. Laid out as winter_props.gd; the shapes are in beach_props_shapes.gd, the one
# material all of them share in beach_props_shaders.gd: each is one mesh and one draw, and a second copy costs nothing.
extends RefCounted

# (read when first asked for, not before the menu: it only makes shapes. Dec 25)
static var Shapes: GDScript:
	get:
		if Shapes == null:
			Shapes = load("res://scripts/beach_props_shapes.gd")
		return Shapes
const Mats = preload("res://scripts/beach_props_shaders.gd")

# id: [label, size (measured: built_size()), its palette sections]   (nothing under about 0.15 m2 seen from the side: prop_library.gd SMALL)
const SPECS := {
	"beach_lounger": ["Beach lounger", Vector3(0.712, 0.923, 1.886), ["Furniture", "Decorations"]],
	"beach_surfboard": ["Surfboard (stood in its stand)", Vector3(0.62, 1.995, 0.49), ["Sports", "Decorations"]],
	"beach_ring": ["Swim ring", Vector3(1.012, 0.33, 0.986), ["Sports", "Party"]],
	"beach_cooler": ["Cool box", Vector3(0.713, 0.495, 0.451), ["Kitchen", "Decorations"]],
	"beach_towels": ["Stack of beach towels", Vector3(0.577, 0.452, 0.458), ["Decorations"]],
	"beach_basket": ["Beach basket", Vector3(0.591, 0.612, 0.404), ["Decorations"]],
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


# Every material a prop here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [Mats.material()]


static var _cache := {}   # id -> [mesh, how it is moved to stand on the ground, its size]


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		var mesh: ArrayMesh = Shapes.build(id).mesh()
		var box := mesh.get_aabb()
		_cache[id] = [mesh, Vector3(-box.get_center().x, -box.position.y, -box.get_center().z), box.size]
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "m_beach"
	mi.mesh = _cache[id][0]
	mi.position = _cache[id][1]
	mi.material_override = Mats.material()
	mi.set_meta("clean", true)   # (no dirt over cloth and vinyl; snow still settles)
	root.add_child(mi)
	return root


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][2]
