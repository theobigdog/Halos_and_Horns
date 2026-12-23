# STAND-IN (Dec 23 2026): the shapes here are plain boxes until the real builder is written. The names and functions below are what
# hollow_buildings.gd, building_looks.gd, editor.gd, fx_warmup.gd and test_faces.gd already call: keep them.
extends RefCounted

const KINDS := {"winter_tree": "Decorated winter tree", "light_string": "String of colored lights"}
const SIZES := {"winter_tree": Vector3(4.0, 6.6, 4.0), "light_string": Vector3(6.0, 0.6, 0.12)}   # x, y, z in metres; origin = bottom middle (the string: its ends are at the top, x = -3 and 3)
const LOOKS := {"winter_tree": ["Red and gold", "Silver and blue", "Hellish: ember and iron"], "light_string": ["Many colors", "Warm white", "Red and green", "Hellish ember"]}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	return ["Decorations", "Plants/landscaping"] if kind == "winter_tree" else ["Decorations", "Lighting"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return []


static func make(kind: String, _look := 0) -> Node3D:
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var mi := MeshInstance3D.new()
	mi.name = "Standin"
	var bm := BoxMesh.new()
	bm.size = size(kind)
	mi.mesh = bm
	mi.position.y = bm.size.y * 0.5
	root.add_child(mi)
	return root
